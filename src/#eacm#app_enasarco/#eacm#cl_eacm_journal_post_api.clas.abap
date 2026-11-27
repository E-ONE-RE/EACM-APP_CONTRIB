CLASS /eacm/cl_eacm_journal_post_api DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_gl_item,
        gl_account         TYPE c LENGTH 10,
        amount             TYPE decfloat34,
        currency_code      TYPE c LENGTH 3,
        debit_credit_code  TYPE c LENGTH 1,
        cost_center        TYPE c LENGTH 10,
        order_number       TYPE c LENGTH 12,
        profit_center      TYPE c LENGTH 10,
        transaction_type   TYPE c LENGTH 3,
        tax_code           TYPE mwskz,
        assignment_ref     TYPE c LENGTH 18,
        item_text          TYPE c LENGTH 50,
        supplier           TYPE c LENGTH 10,
        special_gl_code    TYPE c LENGTH 1,
      END OF ty_gl_item,
      tt_gl_item TYPE STANDARD TABLE OF ty_gl_item WITH DEFAULT KEY,
      tt_message_detail TYPE STANDARD TABLE OF string WITH EMPTY KEY,
      BEGIN OF ty_request,
        company_code                 TYPE c LENGTH 4,
        document_date                TYPE d,
        posting_date                 TYPE d,
        accounting_document_type     TYPE c LENGTH 2,
        original_reference_document  TYPE c LENGTH 16,
        document_header_text         TYPE c LENGTH 25,
        created_by_user              TYPE syuname,
        items                        TYPE tt_gl_item,
        " Test run: the backend runs all business checks (document splitting, tax,
        " account assignment) and returns its messages, but posts nothing.
        simulate                     TYPE abap_bool,
      END OF ty_request,
      BEGIN OF ty_response,
        success              TYPE abap_bool,
        accounting_document  TYPE c LENGTH 10,
        fiscal_year          TYPE c LENGTH 4,
        message_text         TYPE string,
        message_details      TYPE tt_message_detail,
      END OF ty_response.

    METHODS post_journal_entry
      IMPORTING
        is_request        TYPE ty_request
      RETURNING
        VALUE(rs_result)  TYPE ty_response.

  PRIVATE SECTION.
    TYPES tt_log_note TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    "! Builds the ProductTaxItem collection. FI rejects a document that carries a tax
    "! code on an item but no tax line ("Tax statement item missing for tax code ...",
    "! FF805), so one tax line per distinct code is emitted, with the base taken from
    "! the items that carry it. The tax amount itself is left at zero - the codes in
    "! use for commissions are 0% - and the backend recalculates it anyway.
    METHODS append_product_tax_items
      IMPORTING is_request       TYPE ty_request
      CHANGING  cs_journal_entry TYPE any.

    METHODS append_creditor_item
      IMPORTING
        is_item          TYPE ty_gl_item
        iv_item_no       TYPE i
      CHANGING
        cs_journal_entry TYPE any.

    METHODS set_component
      IMPORTING
        iv_names  TYPE string
        iv_value  TYPE any
      CHANGING
        cs_struct TYPE any.

    CONSTANTS mc_param_post_mode TYPE /eacm/params-parameter_id VALUE 'GC_JE_POST_MODE'.
    CONSTANTS mc_mode_soap       TYPE string VALUE 'SOAP'.
    CONSTANTS mc_mode_rest       TYPE string VALUE 'REST'.

    CONSTANTS mc_param_tax_cond_type   TYPE /eacm/params-parameter_id VALUE 'GC_JE_TAX_COND_TYPE'.
    CONSTANTS mc_default_tax_cond_type TYPE /eacm/params-value        VALUE 'MWVS'.

    "! Condition type (KSCHL) of a tax line - FI rejects a ProductTaxItem without one
    "! ("KSCHL is empty", FF804). /EACM/PARAMS GC_JE_TAX_COND_TYPE_<tax code> first,
    "! then GC_JE_TAX_COND_TYPE, else input tax MWVS.
    METHODS tax_condition_type
      IMPORTING iv_tax_code              TYPE mwskz
      RETURNING VALUE(rv_condition_type) TYPE /eacm/condition_type_gfn.

    "! Transport in use, from /EACM/PARAMS GC_JE_POST_MODE. Defaults to SOAP when the
    "! row is missing or empty, so an unseeded system keeps the direct backend call.
    METHODS post_mode
      RETURNING VALUE(rv_mode) TYPE string.

    "! REST branch: the same flat request goes to the CPI iFlow instead of the SOAP
    "! backend. Only the transport differs - determination and item building upstream
    "! are untouched, which is what makes the switch a pure configuration change.
    METHODS post_via_cpi
      IMPORTING is_request       TYPE ty_request
      RETURNING VALUE(rs_result) TYPE ty_response.

    METHODS persist_api_response_log
      IMPORTING
        is_request  TYPE ty_request
        is_response TYPE /eacm/cl_api_je_post_sync=>ty_response.

    METHODS persist_api_log_entry
      IMPORTING
        iv_step TYPE csequence
        iv_info TYPE csequence OPTIONAL
        iv_full TYPE csequence OPTIONAL.

    METHODS extract_response_notes
      IMPORTING
        is_response     TYPE /eacm/cl_api_je_post_sync=>ty_response
      RETURNING
        VALUE(rt_notes) TYPE tt_log_note.

    METHODS collect_log_notes
      IMPORTING
        is_container TYPE any
      CHANGING
        ct_notes     TYPE tt_log_note.

ENDCLASS.



CLASS /EACM/CL_EACM_JOURNAL_POST_API IMPLEMENTATION.


  METHOD post_journal_entry.

    DATA ls_req TYPE /eacm/cl_api_je_post_sync=>ty_request.
    DATA lv_item_no TYPE i.

    FIELD-SYMBOLS:
      <bulk_confirmation>    TYPE any,
      <confirmation_table>   TYPE STANDARD TABLE,
      <confirmation>         TYPE any,
      <journal_confirmation> TYPE any,
      <accounting_document>  TYPE any,
      <fiscal_year>          TYPE any,
      <api_field>            TYPE any,
      <api_structure>        TYPE any,
      <api_content>          TYPE any.

    IF is_request-items IS INITIAL.
      rs_result-success = abap_false.
      rs_result-message_text = 'Nessuna riga contabile da registrare.'.
      RETURN.
    ENDIF.

    IF post_mode( ) = mc_mode_rest.
      rs_result = post_via_cpi( is_request ).
      RETURN.
    ENDIF.

    TRY.

        ls_req-journal_entry_bulk_create_requ-message_header-uuid-content =
          cl_system_uuid=>create_uuid_c32_static( ).
        GET TIME STAMP FIELD
          ls_req-journal_entry_bulk_create_requ-message_header-creation_date_time.
        ls_req-journal_entry_bulk_create_requ-message_header-test_data_indicator =
          is_request-simulate.

        APPEND INITIAL LINE TO
          ls_req-journal_entry_bulk_create_requ-journal_entry_create_request
          ASSIGNING FIELD-SYMBOL(<request>).

        <request>-message_header-uuid-content =
          cl_system_uuid=>create_uuid_c32_static( ).
        GET TIME STAMP FIELD <request>-message_header-creation_date_time.
        <request>-message_header-test_data_indicator = is_request-simulate.

        <request>-journal_entry-original_reference_document_ty = 'BKPFF'.
        <request>-journal_entry-business_transaction_type        = 'RFBU'.
        <request>-journal_entry-accounting_document_type         = is_request-accounting_document_type .
        <request>-journal_entry-company_code                     = is_request-company_code.
        <request>-journal_entry-document_date                    = is_request-document_date.
        <request>-journal_entry-posting_date                     = is_request-posting_date.
        <request>-journal_entry-created_by_user                  = is_request-created_by_user.
        <request>-journal_entry-document_header_text             = is_request-document_header_text.
        <request>-journal_entry-original_reference_document      = is_request-original_reference_document.

        LOOP AT is_request-items INTO DATA(ls_item).

          ADD 1 TO lv_item_no.

          " Vendor lines cannot be posted as plain G/L items: a Special G/L
          " indicator only exists on CreditorItem. See append_creditor_item.
          IF ls_item-supplier IS NOT INITIAL.
            append_creditor_item(
              EXPORTING
                is_item          = ls_item
                iv_item_no       = lv_item_no
              CHANGING
                cs_journal_entry = <request>-journal_entry ).
            CONTINUE.
          ENDIF.

          APPEND INITIAL LINE TO <request>-journal_entry-item
            ASSIGNING FIELD-SYMBOL(<api_item>).

          UNASSIGN <api_field>.
          ASSIGN COMPONENT 'REFERENCEDOCUMENTITEM'
            OF STRUCTURE <api_item> TO <api_field>.
          IF <api_field> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'REFERENCE_DOCUMENT_ITEM'
              OF STRUCTURE <api_item> TO <api_field>.
          ENDIF.
          IF <api_field> IS ASSIGNED.
            <api_field> = lv_item_no.
          ENDIF.

          UNASSIGN <api_structure>.
          ASSIGN COMPONENT 'GLACCOUNT'
            OF STRUCTURE <api_item> TO <api_structure>.
          IF <api_structure> IS ASSIGNED.
            UNASSIGN <api_field>.
            ASSIGN COMPONENT 'CONTENT'
              OF STRUCTURE <api_structure> TO <api_field>.
            IF <api_field> IS ASSIGNED.
              <api_field> = ls_item-gl_account.
            ENDIF.
          ENDIF.

          UNASSIGN <api_field>.
          ASSIGN COMPONENT 'DOCUMENTITEMTEXT'
            OF STRUCTURE <api_item> TO <api_field>.
          IF <api_field> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'DOCUMENT_ITEM_TEXT'
              OF STRUCTURE <api_item> TO <api_field>.
          ENDIF.
          IF <api_field> IS ASSIGNED.
            <api_field> = ls_item-item_text.
          ENDIF.

          UNASSIGN <api_field>.
          ASSIGN COMPONENT 'ASSIGNMENTREFERENCE'
            OF STRUCTURE <api_item> TO <api_field>.
          IF <api_field> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'ASSIGNMENT_REFERENCE'
              OF STRUCTURE <api_item> TO <api_field>.
          ENDIF.
          IF <api_field> IS ASSIGNED.
            <api_field> = ls_item-assignment_ref.
          ENDIF.

          UNASSIGN <api_field>.
          ASSIGN COMPONENT 'DEBITCREDITCODE'
            OF STRUCTURE <api_item> TO <api_field>.
          IF <api_field> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'DEBIT_CREDIT_CODE'
              OF STRUCTURE <api_item> TO <api_field>.
          ENDIF.
          IF <api_field> IS ASSIGNED.
            <api_field> = ls_item-debit_credit_code.
          ENDIF.

          IF ls_item-transaction_type IS NOT INITIAL.
            UNASSIGN <api_field>.
            ASSIGN COMPONENT 'FINANCIALTRANSACTIONTYPE'
              OF STRUCTURE <api_item> TO <api_field>.
            IF <api_field> IS NOT ASSIGNED.
              ASSIGN COMPONENT 'FINANCIAL_TRANSACTION_TYPE'
                OF STRUCTURE <api_item> TO <api_field>.
            ENDIF.
            IF <api_field> IS ASSIGNED.
              UNASSIGN <api_content>.
              ASSIGN COMPONENT 'CONTENT'
                OF STRUCTURE <api_field> TO <api_content>.
              IF <api_content> IS ASSIGNED.
                <api_content> = ls_item-transaction_type.
              ELSE.
                <api_field> = ls_item-transaction_type.
              ENDIF.
            ENDIF.
          ENDIF.

          UNASSIGN <api_structure>.
          ASSIGN COMPONENT 'AMOUNTINTRANSACTIONCURRENCY'
            OF STRUCTURE <api_item> TO <api_structure>.
          IF <api_structure> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'AMOUNT_IN_TRANSACTION_CURRENCY'
              OF STRUCTURE <api_item> TO <api_structure>.
          ENDIF.

          IF <api_structure> IS ASSIGNED.
            UNASSIGN <api_field>.
            ASSIGN COMPONENT 'CURRENCYCODE'
              OF STRUCTURE <api_structure> TO <api_field>.
            IF <api_field> IS NOT ASSIGNED.
              ASSIGN COMPONENT 'CURRENCY_CODE'
                OF STRUCTURE <api_structure> TO <api_field>.
            ENDIF.
            IF <api_field> IS ASSIGNED.
              <api_field> = ls_item-currency_code.
            ENDIF.

            UNASSIGN <api_field>.
            ASSIGN COMPONENT 'CONTENT'
              OF STRUCTURE <api_structure> TO <api_field>.
            IF <api_field> IS ASSIGNED.
              IF ls_item-debit_credit_code = 'H'.
                <api_field> = ls_item-amount * -1.
              ELSE.
                <api_field> = ls_item-amount.
              ENDIF.
            ENDIF.
          ENDIF.

          IF ls_item-cost_center IS NOT INITIAL OR
             ls_item-order_number IS NOT INITIAL OR
             ls_item-profit_center IS NOT INITIAL.
            UNASSIGN <api_structure>.
            ASSIGN COMPONENT 'ACCOUNTASSIGNMENT'
              OF STRUCTURE <api_item> TO <api_structure>.
            IF <api_structure> IS NOT ASSIGNED.
              ASSIGN COMPONENT 'ACCOUNT_ASSIGNMENT'
                OF STRUCTURE <api_item> TO <api_structure>.
            ENDIF.

            IF <api_structure> IS ASSIGNED AND ls_item-cost_center IS NOT INITIAL.
              UNASSIGN <api_field>.
              ASSIGN COMPONENT 'COSTCENTER'
                OF STRUCTURE <api_structure> TO <api_field>.
              IF <api_field> IS NOT ASSIGNED.
                ASSIGN COMPONENT 'COST_CENTER'
                  OF STRUCTURE <api_structure> TO <api_field>.
              ENDIF.
              IF <api_field> IS ASSIGNED.
                <api_field> = ls_item-cost_center.
              ENDIF.
            ENDIF.

            IF <api_structure> IS ASSIGNED AND ls_item-order_number IS NOT INITIAL.
              UNASSIGN <api_field>.
              ASSIGN COMPONENT 'ORDERID'
                OF STRUCTURE <api_structure> TO <api_field>.
              IF <api_field> IS NOT ASSIGNED.
                ASSIGN COMPONENT 'ORDER_ID'
                  OF STRUCTURE <api_structure> TO <api_field>.
              ENDIF.
              IF <api_field> IS ASSIGNED.
                <api_field> = ls_item-order_number.
              ENDIF.
            ENDIF.

            IF <api_structure> IS ASSIGNED AND ls_item-profit_center IS NOT INITIAL.
              UNASSIGN <api_field>.
              ASSIGN COMPONENT 'PROFITCENTER'
                OF STRUCTURE <api_structure> TO <api_field>.
              IF <api_field> IS NOT ASSIGNED.
                ASSIGN COMPONENT 'PROFIT_CENTER'
                  OF STRUCTURE <api_structure> TO <api_field>.
              ENDIF.
              IF <api_field> IS ASSIGNED.
                <api_field> = ls_item-profit_center.
              ENDIF.
            ENDIF.
          ENDIF.

          IF ls_item-tax_code IS NOT INITIAL.
            UNASSIGN <api_structure>.
            ASSIGN COMPONENT 'TAX'
              OF STRUCTURE <api_item> TO <api_structure>.
            IF <api_structure> IS ASSIGNED.
              UNASSIGN <api_field>.
              ASSIGN COMPONENT 'TAXCODE'
                OF STRUCTURE <api_structure> TO <api_field>.
              IF <api_field> IS NOT ASSIGNED.
                ASSIGN COMPONENT 'TAX_CODE'
                  OF STRUCTURE <api_structure> TO <api_field>.
              ENDIF.
              IF <api_field> IS ASSIGNED.
                UNASSIGN <api_content>.
                ASSIGN COMPONENT 'CONTENT' OF STRUCTURE <api_field> TO <api_content>.
                IF <api_content> IS ASSIGNED.
                  <api_content> = ls_item-tax_code.
                ELSE.
                  <api_field> = ls_item-tax_code.
                ENDIF.
              ENDIF.
            ENDIF.
          ENDIF.

        ENDLOOP.

        append_product_tax_items(
          EXPORTING is_request       = is_request
          CHANGING  cs_journal_entry = <request>-journal_entry ).

        DATA(lo_api) = NEW /eacm/cl_api_je_post_sync( ).
        DATA(ls_response) = lo_api->post_sync( ls_req ).

        ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONF'
          OF STRUCTURE ls_response TO <bulk_confirmation>.
        IF <bulk_confirmation> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONFIRMATION'
            OF STRUCTURE ls_response TO <bulk_confirmation>.
        ENDIF.
        IF <bulk_confirmation> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONFIRMAT'
            OF STRUCTURE ls_response TO <bulk_confirmation>.
        ENDIF.
        IF <bulk_confirmation> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNALENTRYBULKCREATECONFIRMATION'
            OF STRUCTURE ls_response TO <bulk_confirmation>.
        ENDIF.

        IF <bulk_confirmation> IS ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
            OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
          IF <confirmation_table> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
              OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
          ENDIF.
          IF <confirmation_table> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
              OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
          ENDIF.
        ENDIF.

        IF <confirmation_table> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
            OF STRUCTURE ls_response TO <confirmation_table>.
        ENDIF.
        IF <confirmation_table> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
            OF STRUCTURE ls_response TO <confirmation_table>.
        ENDIF.
        IF <confirmation_table> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
            OF STRUCTURE ls_response TO <confirmation_table>.
        ENDIF.

        IF <confirmation_table> IS ASSIGNED.
          READ TABLE <confirmation_table>
            ASSIGNING <confirmation>
            INDEX 1.
        ENDIF.

        IF <confirmation> IS ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
            OF STRUCTURE <confirmation> TO <journal_confirmation>.
          IF <journal_confirmation> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
              OF STRUCTURE <confirmation> TO <journal_confirmation>.
          ENDIF.
          IF <journal_confirmation> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
              OF STRUCTURE <confirmation> TO <journal_confirmation>.
          ENDIF.

          IF <journal_confirmation> IS ASSIGNED.
            ASSIGN COMPONENT 'ACCOUNTING_DOCUMENT'
              OF STRUCTURE <journal_confirmation> TO <accounting_document>.
            IF <accounting_document> IS NOT ASSIGNED.
              ASSIGN COMPONENT 'ACCOUNTINGDOCUMENT'
                OF STRUCTURE <journal_confirmation> TO <accounting_document>.
            ENDIF.
            ASSIGN COMPONENT 'FISCAL_YEAR'
              OF STRUCTURE <journal_confirmation> TO <fiscal_year>.
            IF <fiscal_year> IS NOT ASSIGNED.
              ASSIGN COMPONENT 'FISCALYEAR'
                OF STRUCTURE <journal_confirmation> TO <fiscal_year>.
            ENDIF.
          ENDIF.

          IF <accounting_document> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'ACCOUNTING_DOCUMENT'
              OF STRUCTURE <confirmation> TO <accounting_document>.
          ENDIF.
          IF <accounting_document> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'ACCOUNTINGDOCUMENT'
              OF STRUCTURE <confirmation> TO <accounting_document>.
          ENDIF.
          IF <fiscal_year> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'FISCAL_YEAR'
              OF STRUCTURE <confirmation> TO <fiscal_year>.
          ENDIF.
          IF <fiscal_year> IS NOT ASSIGNED.
            ASSIGN COMPONENT 'FISCALYEAR'
              OF STRUCTURE <confirmation> TO <fiscal_year>.
          ENDIF.
        ENDIF.

        IF <accounting_document> IS ASSIGNED
           AND <accounting_document> IS NOT INITIAL
           AND <accounting_document> <> '0000000000'.
          rs_result-success = abap_true.
          rs_result-accounting_document = <accounting_document>.
          IF <fiscal_year> IS ASSIGNED.
            rs_result-fiscal_year = <fiscal_year>.
          ENDIF.
          rs_result-message_text =
            |Documento contabile creato: { rs_result-accounting_document }|.
        ELSE.
          DATA(lt_response_notes) = extract_response_notes( ls_response ).

          rs_result-success = abap_false.
          rs_result-message_details = lt_response_notes.
          rs_result-message_text = COND #(
            WHEN lt_response_notes IS NOT INITIAL
            THEN 'Documento contabile non restituito dalla API. Dettagli nei messaggi successivi.'
            ELSE 'Documento contabile non restituito dalla API. Verificare log SOAP/AIF.' ).

          TRY.
              persist_api_response_log(
                is_request  = is_request
                is_response = ls_response ).
            CATCH cx_root.
              " Il log non deve sostituire i messaggi restituiti dalla API.
              return.
          ENDTRY.
        ENDIF.

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        DATA(lv_api_error_text) = COND string(
          WHEN lx_api->mv_context IS NOT INITIAL THEN lx_api->mv_context
          ELSE lx_api->get_text( ) ).

        IF lx_api->previous IS BOUND.
          lv_api_error_text =
            |{ lv_api_error_text } Underlying: { lx_api->previous->get_text( ) }|.
        ENDIF.

        rs_result-success = abap_false.
        rs_result-message_text = lv_api_error_text.

        TRY.
            persist_api_log_entry(
              iv_step = 'POST_SYNC_EXCEPTION'
              iv_info = 'SOAP/API exception'
              iv_full = lv_api_error_text ).
          CATCH cx_root.
            " Conserva l'eccezione originale anche se il log fallisce.
            return.
        ENDTRY.

      CATCH cx_uuid_error INTO DATA(lx_uuid).
        rs_result-success = abap_false.
        rs_result-message_text = lx_uuid->get_text( ).

    ENDTRY.

  ENDMETHOD.


  METHOD append_creditor_item.

    FIELD-SYMBOLS:
      <creditor_table> TYPE STANDARD TABLE,
      <creditor_item>  TYPE any,
      <sub_structure>  TYPE any.

    ASSIGN COMPONENT 'CREDITOR_ITEM'
      OF STRUCTURE cs_journal_entry TO <creditor_table>.
    IF <creditor_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'CREDITORITEM'
        OF STRUCTURE cs_journal_entry TO <creditor_table>.
    ENDIF.
    IF <creditor_table> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    APPEND INITIAL LINE TO <creditor_table> ASSIGNING <creditor_item>.

    set_component( EXPORTING iv_names  = `REFERENCEDOCUMENTITEM;REFERENCE_DOCUMENT_ITEM`
                             iv_value  = iv_item_no
                   CHANGING  cs_struct = <creditor_item> ).

    set_component( EXPORTING iv_names  = `CREDITOR;SUPPLIER`
                             iv_value  = is_item-supplier
                   CHANGING  cs_struct = <creditor_item> ).

    set_component( EXPORTING iv_names  = `DEBITCREDITCODE;DEBIT_CREDIT_CODE`
                             iv_value  = is_item-debit_credit_code
                   CHANGING  cs_struct = <creditor_item> ).

    set_component( EXPORTING iv_names  = `DOCUMENTITEMTEXT;DOCUMENT_ITEM_TEXT`
                             iv_value  = is_item-item_text
                   CHANGING  cs_struct = <creditor_item> ).

    set_component( EXPORTING iv_names  = `ASSIGNMENTREFERENCE;ASSIGNMENT_REFERENCE`
                             iv_value  = is_item-assignment_ref
                   CHANGING  cs_struct = <creditor_item> ).

    " Same sign convention as the G/L items: the credit side goes over the wire negative.
    UNASSIGN <sub_structure>.
    ASSIGN COMPONENT 'AMOUNTINTRANSACTIONCURRENCY'
      OF STRUCTURE <creditor_item> TO <sub_structure>.
    IF <sub_structure> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'AMOUNT_IN_TRANSACTION_CURRENCY'
        OF STRUCTURE <creditor_item> TO <sub_structure>.
    ENDIF.
    IF <sub_structure> IS ASSIGNED.
      set_component( EXPORTING iv_names  = `CURRENCYCODE;CURRENCY_CODE`
                               iv_value  = is_item-currency_code
                     CHANGING  cs_struct = <sub_structure> ).

      DATA(lv_amount) = COND decfloat34(
        WHEN is_item-debit_credit_code = 'H' THEN is_item-amount * -1
        ELSE is_item-amount ).

      set_component( EXPORTING iv_names  = `CONTENT`
                               iv_value  = lv_amount
                     CHANGING  cs_struct = <sub_structure> ).
    ENDIF.

    " Special G/L indicator (BSEG-UMSKZ, classic BBSEG-NEWUM). The API parks it one
    " level below the item, under DownPaymentTerms — there is no field for it
    " directly on CreditorItem.
    IF is_item-special_gl_code IS NOT INITIAL.
      UNASSIGN <sub_structure>.
      ASSIGN COMPONENT 'DOWNPAYMENTTERMS'
        OF STRUCTURE <creditor_item> TO <sub_structure>.
      IF <sub_structure> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'DOWN_PAYMENT_TERMS'
          OF STRUCTURE <creditor_item> TO <sub_structure>.
      ENDIF.
      IF <sub_structure> IS ASSIGNED.
        set_component( EXPORTING iv_names  = `SPECIALGLCODE;SPECIAL_GLCODE`
                                 iv_value  = is_item-special_gl_code
                       CHANGING  cs_struct = <sub_structure> ).
      ENDIF.
    ENDIF.

  ENDMETHOD.


  METHOD set_component.

    FIELD-SYMBOLS <target> TYPE any.

    SPLIT iv_names AT ';' INTO TABLE DATA(lt_names).

    LOOP AT lt_names INTO DATA(lv_name).
      UNASSIGN <target>.
      ASSIGN COMPONENT lv_name OF STRUCTURE cs_struct TO <target>.
      IF <target> IS ASSIGNED.
        <target> = iv_value.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD append_product_tax_items.

    TYPES: BEGIN OF ty_tax_base,
             tax_code      TYPE mwskz,
             currency_code TYPE c LENGTH 3,
             amount        TYPE decfloat34,
           END OF ty_tax_base.
    DATA lt_base TYPE STANDARD TABLE OF ty_tax_base WITH EMPTY KEY.

    FIELD-SYMBOLS:
      <tax_table>     TYPE STANDARD TABLE,
      <tax_item>      TYPE any,
      <sub_structure> TYPE any,
      <api_field>     TYPE any.

    " One base per tax code; the credit side reduces it, exactly as on the wire.
    LOOP AT is_request-items INTO DATA(ls_item).
      IF ls_item-tax_code IS INITIAL
        OR ls_item-supplier IS NOT INITIAL. "EM: aggiunto altrimenti dava 0 come imponibile
        CONTINUE.
      ENDIF.

      DATA(lv_signed) = COND decfloat34(
        WHEN ls_item-debit_credit_code = 'H' THEN ls_item-amount * -1
        ELSE ls_item-amount ).

      ASSIGN lt_base[ tax_code = ls_item-tax_code ] TO FIELD-SYMBOL(<ls_base>).
      IF sy-subrc = 0.
        <ls_base>-amount += lv_signed.
      ELSE.
        APPEND VALUE #( tax_code      = ls_item-tax_code
                        currency_code = ls_item-currency_code
                        amount        = lv_signed ) TO lt_base.
      ENDIF.
    ENDLOOP.

    IF lt_base IS INITIAL.
      RETURN.
    ENDIF.

    ASSIGN COMPONENT 'PRODUCT_TAX_ITEM' OF STRUCTURE cs_journal_entry TO <tax_table>.
    IF <tax_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'PRODUCTTAXITEM' OF STRUCTURE cs_journal_entry TO <tax_table>.
    ENDIF.
    IF <tax_table> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    " Tax lines need their own item numbers, continuing after the G/L and
    " creditor items (numbered 1..n in post_journal_entry).
    DATA(lv_item_no) = lines( is_request-items ).

    LOOP AT lt_base INTO DATA(ls_base).
      APPEND INITIAL LINE TO <tax_table> ASSIGNING <tax_item>.
      lv_item_no += 1.

      set_component( EXPORTING iv_names  = `REFERENCEDOCUMENTITEM;REFERENCE_DOCUMENT_ITEM`
                               iv_value  = lv_item_no
                     CHANGING  cs_struct = <tax_item> ).

      " TaxCode is a coded field: fill CONTENT when the generated proxy nests it.
      UNASSIGN <sub_structure>.
      ASSIGN COMPONENT 'TAXCODE' OF STRUCTURE <tax_item> TO <sub_structure>.
      IF <sub_structure> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'TAX_CODE' OF STRUCTURE <tax_item> TO <sub_structure>.
      ENDIF.
      IF <sub_structure> IS ASSIGNED.
        UNASSIGN <api_field>.
        ASSIGN COMPONENT 'CONTENT' OF STRUCTURE <sub_structure> TO <api_field>.
        IF <api_field> IS ASSIGNED.
          <api_field> = ls_base-tax_code.
        ELSE.
          <sub_structure> = ls_base-tax_code.
        ENDIF.
      ENDIF.

      set_component( EXPORTING iv_names  = `CONDITIONTYPE;CONDITION_TYPE`
                               iv_value  = tax_condition_type( ls_base-tax_code )
                     CHANGING  cs_struct = <tax_item> ).

      set_component( EXPORTING iv_names  = `DEBITCREDITCODE;DEBIT_CREDIT_CODE`
                               iv_value  = COND /eacm/debit_credit_code(
                                             WHEN ls_base-amount < 0 THEN 'H' ELSE 'S' )
                     CHANGING  cs_struct = <tax_item> ).

      " Tax amount stays zero; only the base is reported.
      UNASSIGN <sub_structure>.
      ASSIGN COMPONENT 'AMOUNTINTRANSACTIONCURRENCY'
        OF STRUCTURE <tax_item> TO <sub_structure>.
      IF <sub_structure> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'AMOUNT_IN_TRANSACTION_CURRENCY'
          OF STRUCTURE <tax_item> TO <sub_structure>.
      ENDIF.
      IF <sub_structure> IS ASSIGNED.
        set_component( EXPORTING iv_names  = `CURRENCYCODE;CURRENCY_CODE`
                                 iv_value  = ls_base-currency_code
                       CHANGING  cs_struct = <sub_structure> ).
        set_component( EXPORTING iv_names  = `CONTENT`
                                 iv_value  = CONV decfloat34( 0 )
                       CHANGING  cs_struct = <sub_structure> ).
      ENDIF.

      UNASSIGN <sub_structure>.
      ASSIGN COMPONENT 'TAXBASEAMOUNTINTRANSCRCY'
        OF STRUCTURE <tax_item> TO <sub_structure>.
      IF <sub_structure> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'TAX_BASE_AMOUNT_IN_TRANS_CRCY'
          OF STRUCTURE <tax_item> TO <sub_structure>.
      ENDIF.
      IF <sub_structure> IS ASSIGNED.
        set_component( EXPORTING iv_names  = `CURRENCYCODE;CURRENCY_CODE`
                                 iv_value  = ls_base-currency_code
                       CHANGING  cs_struct = <sub_structure> ).
        set_component( EXPORTING iv_names  = `CONTENT`
                                 iv_value  = abs( ls_base-amount )
                       CHANGING  cs_struct = <sub_structure> ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD post_mode.

    rv_mode = to_upper( CONV string(
      /eacm/cl_api_config=>value_or( iv_primary = mc_param_post_mode
                                     iv_default = CONV #( mc_mode_soap ) ) ) ).

  ENDMETHOD.


  METHOD tax_condition_type.

    rv_condition_type = to_upper( CONV string(
      /eacm/cl_api_config=>value_or(
        iv_primary  = CONV #( |{ mc_param_tax_cond_type }_{ iv_tax_code }| )
        iv_fallback = mc_param_tax_cond_type
        iv_default  = mc_default_tax_cond_type ) ) ).

  ENDMETHOD.


  METHOD post_via_cpi.

    DATA ls_rest TYPE /eacm/cl_api_je_post_sync=>ty_rest_request.

    ls_rest-company_code                = is_request-company_code.
    ls_rest-document_date               = is_request-document_date.
    ls_rest-posting_date                = is_request-posting_date.
    ls_rest-accounting_document_type    = is_request-accounting_document_type.
    ls_rest-original_reference_document = is_request-original_reference_document.
    ls_rest-document_header_text        = is_request-document_header_text.
    ls_rest-created_by_user             = is_request-created_by_user.

    LOOP AT is_request-items INTO DATA(ls_item).
      APPEND CORRESPONDING #( ls_item ) TO ls_rest-items.
    ENDLOOP.

    TRY.
        DATA(ls_resp) = NEW /eacm/cl_api_je_post_sync( )->post_sync_rest( ls_rest ).

        rs_result-success             = ls_resp-success.
        rs_result-accounting_document = ls_resp-accounting_document.
        rs_result-fiscal_year         = ls_resp-fiscal_year.
        rs_result-message_details     = ls_resp-message_details.
        rs_result-message_text        = COND #(
          WHEN ls_resp-message_text IS NOT INITIAL THEN ls_resp-message_text
          WHEN ls_resp-success = abap_true
          THEN |Documento contabile creato: { ls_resp-accounting_document }|
          ELSE 'Documento contabile non restituito dalla API (CPI).' ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        DATA(lv_text) = COND string(
          WHEN lx_api->mv_context IS NOT INITIAL THEN lx_api->mv_context
          ELSE lx_api->get_text( ) ).
        IF lx_api->previous IS BOUND.
          lv_text = |{ lv_text } Underlying: { lx_api->previous->get_text( ) }|.
        ENDIF.

        rs_result-success      = abap_false.
        rs_result-message_text = lv_text.

        TRY.
            persist_api_log_entry(
              iv_step = 'POST_CPI_EXCEPTION'
              iv_info = 'CPI/REST exception'
              iv_full = lv_text ).
          CATCH cx_root.
            " Conserva l'eccezione originale anche se il log fallisce.
            return.
        ENDTRY.
    ENDTRY.

  ENDMETHOD.


  METHOD extract_response_notes.
    DATA lt_notes TYPE tt_log_note.
    DATA lv_index TYPE i.

    CONSTANTS lc_detail_len TYPE i VALUE 90.

    FIELD-SYMBOLS:
      <bulk_confirmation>    TYPE any,
      <confirmation_table>   TYPE STANDARD TABLE,
      <confirmation>         TYPE any,
      <journal_confirmation> TYPE any.

    ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONF'
      OF STRUCTURE is_response TO <bulk_confirmation>.
    IF <bulk_confirmation> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONFIRMATION'
        OF STRUCTURE is_response TO <bulk_confirmation>.
    ENDIF.
    IF <bulk_confirmation> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNAL_ENTRY_BULK_CREATE_CONFIRMAT'
        OF STRUCTURE is_response TO <bulk_confirmation>.
    ENDIF.
    IF <bulk_confirmation> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNALENTRYBULKCREATECONFIRMATION'
        OF STRUCTURE is_response TO <bulk_confirmation>.
    ENDIF.

    IF <bulk_confirmation> IS ASSIGNED.
      collect_log_notes(
        EXPORTING
          is_container = <bulk_confirmation>
        CHANGING
          ct_notes     = lt_notes ).

      ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
        OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
      IF <confirmation_table> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
          OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
      ENDIF.
      IF <confirmation_table> IS NOT ASSIGNED.
        ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
          OF STRUCTURE <bulk_confirmation> TO <confirmation_table>.
      ENDIF.
    ENDIF.

    IF <confirmation_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
        OF STRUCTURE is_response TO <confirmation_table>.
    ENDIF.
    IF <confirmation_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
        OF STRUCTURE is_response TO <confirmation_table>.
    ENDIF.
    IF <confirmation_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
        OF STRUCTURE is_response TO <confirmation_table>.
    ENDIF.

    IF <confirmation_table> IS ASSIGNED.
      LOOP AT <confirmation_table> ASSIGNING <confirmation>.
        collect_log_notes(
          EXPORTING
            is_container = <confirmation>
          CHANGING
            ct_notes     = lt_notes ).

        UNASSIGN <journal_confirmation>.
        ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMATION'
          OF STRUCTURE <confirmation> TO <journal_confirmation>.
        IF <journal_confirmation> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNAL_ENTRY_CREATE_CONFIRMAT'
            OF STRUCTURE <confirmation> TO <journal_confirmation>.
        ENDIF.
        IF <journal_confirmation> IS NOT ASSIGNED.
          ASSIGN COMPONENT 'JOURNALENTRYCREATECONFIRMATION'
            OF STRUCTURE <confirmation> TO <journal_confirmation>.
        ENDIF.

        IF <journal_confirmation> IS ASSIGNED.
          collect_log_notes(
            EXPORTING
              is_container = <journal_confirmation>
            CHANGING
              ct_notes     = lt_notes ).
        ENDIF.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_notes INTO DATA(lv_note).
      lv_index += 1.
      DATA(lv_remaining_note) = lv_note.
      DATA(lv_first_part) = abap_true.

      WHILE lv_remaining_note IS NOT INITIAL.
        DATA(lv_prefix) = COND string(
          WHEN lv_first_part = abap_true
          THEN |{ lv_index }. |
          ELSE |{ lv_index }. continua: | ).

        DATA(lv_take) = lc_detail_len - strlen( lv_prefix ).

        IF strlen( lv_remaining_note ) < lv_take.
          lv_take = strlen( lv_remaining_note ).
        ENDIF.

        DATA(lv_part) = substring(
          val = lv_remaining_note
          off = 0
          len = lv_take ).

        APPEND |{ lv_prefix }{ lv_part }| TO rt_notes.

        IF strlen( lv_remaining_note ) > lv_take.
          lv_remaining_note = substring(
            val = lv_remaining_note
            off = lv_take ).
        ELSE.
          CLEAR lv_remaining_note.
        ENDIF.

        lv_first_part = abap_false.
      ENDWHILE.
    ENDLOOP.
  ENDMETHOD.


  METHOD collect_log_notes.
    FIELD-SYMBOLS:
      <log>        TYPE any,
      <item_table> TYPE STANDARD TABLE,
      <item>       TYPE any,
      <note>       TYPE any.

    ASSIGN COMPONENT 'LOG' OF STRUCTURE is_container TO <log>.
    IF <log> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    ASSIGN COMPONENT 'ITEM' OF STRUCTURE <log> TO <item_table>.
    IF <item_table> IS NOT ASSIGNED.
      ASSIGN COMPONENT 'ITEMS' OF STRUCTURE <log> TO <item_table>.
    ENDIF.
    IF <item_table> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    LOOP AT <item_table> ASSIGNING <item>.
      UNASSIGN <note>.
      ASSIGN COMPONENT 'NOTE' OF STRUCTURE <item> TO <note>.
      IF <note> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF <note> IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_note) = CONV string( <note> ).
      CONDENSE lv_note.

      IF lv_note IS INITIAL.
        CONTINUE.
      ENDIF.

      IF NOT line_exists( ct_notes[ table_line = lv_note ] ).
        APPEND lv_note TO ct_notes.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD persist_api_response_log.
    DATA lv_full_text TYPE string.

    TRY.
        lv_full_text = xco_cp_json=>data->from_abap( is_response )->to_string( ).
      CATCH cx_root INTO DATA(lx_json).
        lv_full_text = |Impossibile serializzare la response API: { lx_json->get_text( ) }|.
    ENDTRY.

    persist_api_log_entry(
      iv_step = 'POST_SYNC_RESPONSE'
      iv_info = |No AccountingDocument for { is_request-company_code }/{ is_request-original_reference_document }|
      iv_full = lv_full_text ).
  ENDMETHOD.


  METHOD persist_api_log_entry.
    DATA(lo_log) = NEW /eacm/cl_api_log( iv_api_name = 'JE_POST_SYNC' ).
    lo_log->write(
      iv_step = iv_step
      iv_info = iv_info
      iv_full = iv_full ).
  ENDMETHOD.
ENDCLASS.
