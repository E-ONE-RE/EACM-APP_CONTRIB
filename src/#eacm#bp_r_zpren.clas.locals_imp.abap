CLASS LHC_/EACM/R_ZPREN DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      GET_GLOBAL_AUTHORIZATIONS FOR GLOBAL AUTHORIZATION
        IMPORTING
           REQUEST requested_authorizations FOR /eacm/rZpren
        RESULT result.

    METHODS PostEnasarco
      FOR MODIFY
      IMPORTING keys FOR ACTION /eacm/rZpren~PostEnasarco.

    METHODS calculateEnasarco
      FOR MODIFY
      IMPORTING keys FOR ACTION /eacm/rZpren~calculateEnasarco.
*      RESULT result.
ENDCLASS.

CLASS lsc_/EACM/R_ZPREN DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_SAVER.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS LHC_/EACM/R_ZPREN IMPLEMENTATION.
  METHOD GET_GLOBAL_AUTHORIZATIONS.
  ENDMETHOD.

  METHOD PostEnasarco.

    DATA lv_enqueued_total TYPE i.
    DATA lv_schedule_job TYPE abap_bool.
    data w_kokrs type kokrs.

    /eacm/cl_eacm_posting_request=>clear_pending( ).

    LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_enqueue_key>).
      DATA(lv_enqueue_document_date) = COND d(
        WHEN <ls_enqueue_key>-%param-DocumentDate IS NOT INITIAL
        THEN <ls_enqueue_key>-%param-DocumentDate
        ELSE cl_abap_context_info=>get_system_date( ) ).

      DATA(lv_enqueue_posting_date) = COND d(
        WHEN <ls_enqueue_key>-%param-PostingDate IS NOT INITIAL
        THEN <ls_enqueue_key>-%param-PostingDate
        ELSE cl_abap_context_info=>get_system_date( ) ).

      DATA(lv_enqueue_blart) = COND blart(
        WHEN <ls_enqueue_key>-%param-AccountingDocumentType IS NOT INITIAL
        THEN <ls_enqueue_key>-%param-AccountingDocumentType
        ELSE 'SA' ).

      SELECT SINGLE kokrs
        FROM /eacm/t001
        WHERE bukrs = @<ls_enqueue_key>-%param-Bukrs
        INTO @w_kokrs.

      TRY.
          DATA(lv_enqueued_count) = /eacm/cl_eacm_posting_request=>enqueue(
            VALUE /eacm/cl_eacm_zpren_posting_tm=>ty_selection(
              bukrs    = <ls_enqueue_key>-%param-Bukrs
              bldat    = lv_enqueue_document_date
              budat    = lv_enqueue_posting_date
              blart    = lv_enqueue_blart
              zcdaz    = <ls_enqueue_key>-%param-Zcdaz
              ztpag    = <ls_enqueue_key>-%param-Ztpag
              pa_fratt = <ls_enqueue_key>-%param-AssignmentRule
              p_zuonr  = <ls_enqueue_key>-%param-AssignmentReference
              kokrs    = w_kokrs
              pa_test  = <ls_enqueue_key>-%param-PaTest ) ).

          IF lv_enqueued_count > 0.
            lv_enqueued_total += lv_enqueued_count.
            lv_schedule_job = abap_true.

            APPEND VALUE #(
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-information
                       text     = |Richieste ENASARCO accodate: { lv_enqueued_count }| ) )
              TO reported-/eacm/rzpren.
          ELSE.
            APPEND VALUE #(
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-information
                       text     = 'Nessuna richiesta ENASARCO accodata: periodo gia contabilizzato o gia in elaborazione.' ) )
              TO reported-/eacm/rzpren.
          ENDIF.

        CATCH /eacm/cx_eacm_posting INTO DATA(lx_enqueue).
          APPEND VALUE #(
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lx_enqueue->mv_text ) )
            TO reported-/eacm/rzpren.
      ENDTRY.
    ENDLOOP.

    IF lv_schedule_job = abap_true.
      APPEND VALUE #(
        %msg = new_message_with_text(
                 severity = if_abap_behv_message=>severity-information
                 text     = |Application Job ENASARCO pianificato tra 30 secondi al salvataggio. Richieste totali: { lv_enqueued_total }| ) )
        TO reported-/eacm/rzpren.
    ENDIF.

    RETURN.
*   Vecchia contabilizzazione sincrona disattivata:
*   il pulsante ora accoda /EACM/ZPSTATO e schedula /EACM/APJT_ENAS_POST.
*
*    LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_key>).
*      DATA(lv_document_date) = COND d(
*        WHEN <ls_key>-%param-DocumentDate IS NOT INITIAL
*        THEN <ls_key>-%param-DocumentDate
*        ELSE cl_abap_context_info=>get_system_date( ) ).
*
*      DATA(lv_posting_date) = COND d(
*        WHEN <ls_key>-%param-PostingDate IS NOT INITIAL
*        THEN <ls_key>-%param-PostingDate
*        ELSE cl_abap_context_info=>get_system_date( ) ).
*
*      DATA(lv_blart) = COND blart(
*        WHEN <ls_key>-%param-AccountingDocumentType IS NOT INITIAL
*        THEN <ls_key>-%param-AccountingDocumentType
*        ELSE 'SA' ).
*
*    select single kokrs  from /eacm/t001
*        where bukrs = @<ls_key>-%param-Bukrs
*        into @w_kokrs .
*
*
*      TRY.
*          DATA(lo_job) = NEW /eacm/cl_eacm_posting_job( ).
*          DATA(lt_result) = lo_job->run(
*            VALUE /eacm/cl_eacm_zpren_posting_tm=>ty_selection(
*              bukrs    = <ls_key>-%param-Bukrs
*              bldat    = lv_document_date
*              budat    = lv_posting_date
*              blart    = lv_blart
*              zcdaz    = <ls_key>-%param-Zcdaz
*              ztpag    = <ls_key>-%param-Ztpag
*              pa_fratt = <ls_key>-%param-AssignmentRule
*              p_zuonr  = <ls_key>-%param-AssignmentReference
*              kokrs    = w_kokrs
*              pa_test  = <ls_key>-%param-PaTest ) ).
*
*          LOOP AT lt_result ASSIGNING FIELD-SYMBOL(<ls_error_result>) WHERE success = abap_false.
*            lv_error_count += 1.
*
*            APPEND VALUE #(
*              %msg = new_message_with_text(
*                       severity = if_abap_behv_message=>severity-error
*                       text     = <ls_error_result>-message_text ) ) TO reported-/eacm/rzpren.
*
*            LOOP AT <ls_error_result>-message_details INTO DATA(lv_message_detail).
*              APPEND VALUE #(
*                %msg = new_message_with_text(
*                         severity = if_abap_behv_message=>severity-error
*                         text     = lv_message_detail ) ) TO reported-/eacm/rzpren.
*            ENDLOOP.
*          ENDLOOP.
*
*          IF <ls_key>-%param-PaTest <> abap_true.
*            LOOP AT lt_result ASSIGNING FIELD-SYMBOL(<ls_post_result>) WHERE success = abap_true.
*              DATA ls_post_update LIKE LINE OF lt_post_update.
*              DATA lv_zecon_field TYPE string.
*
*              ls_post_update-Bukrs = <ls_post_result>-bukrs.
*              ls_post_update-Gjahr = <ls_post_result>-gjahr.
*              ls_post_update-Lifnr = <ls_post_result>-lifnr.
*              ls_post_update-Zcdaz = <ls_post_result>-zcdaz.
*              SELECT single name1 from /eacm/zpraa
*              WHERE zcdaz = @ls_post_update-Zcdaz
*              into @ls_post_update-name1.
*
*              IF <ls_post_result>-period_id IS NOT INITIAL.
*                lv_zecon_field = |Zecon{ <ls_post_result>-period_id }|.
*              ELSE.
*                lv_zecon_field = |Zecon{ <ls_post_result>-period_num }|.
*              ENDIF.
*
*              ASSIGN COMPONENT lv_zecon_field OF STRUCTURE ls_post_update TO FIELD-SYMBOL(<lv_zecon>).
*              IF sy-subrc = 0.
*                ASSIGN COMPONENT lv_zecon_field OF STRUCTURE ls_post_update-%control TO FIELD-SYMBOL(<lv_zecon_control>).
*                IF sy-subrc = 0.
*                  <lv_zecon> = 'C'.
*                  <lv_zecon_control> = if_abap_behv=>mk-on.
*                  APPEND ls_post_update TO lt_post_update.
*                ENDIF.
*              ENDIF.
*            ENDLOOP.
*
*            READ TABLE lt_result ASSIGNING FIELD-SYMBOL(<ls_success_result>) WITH KEY success = abap_true.
*            IF sy-subrc = 0.
*              lv_zelfi = lv_document_date(6).
*
*              SELECT SINGLE *
*                FROM /eacm/zpr23
*                WHERE bukrs = @<ls_key>-%param-Bukrs
*                  AND zcimp = 'S'
*                  AND zccon = 'S'
*                  AND zelfi <= @lv_zelfi
*                INTO @DATA(ls_current_zpr23).
*
*              IF sy-subrc = 0.
*                DATA(lv_zecon_db_field) = COND string(
*                  WHEN <ls_success_result>-period_id IS NOT INITIAL
*                  THEN |ZECON_{ <ls_success_result>-period_id }|
*                  ELSE |ZECON{ <ls_success_result>-period_num }| ).
*                DATA(lv_zecef_db_field) = COND string(
*                  WHEN <ls_success_result>-period_id IS NOT INITIAL
*                  THEN |ZECEF_{ <ls_success_result>-period_id }|
*                  ELSE |ZECEF{ <ls_success_result>-period_num }| ).
*
*                READ TABLE lt_zpr23_status_check TRANSPORTING NO FIELDS
*                  WITH KEY bukrs = ls_current_zpr23-bukrs
*                           zccon = ls_current_zpr23-zccon
*                           zcimp = ls_current_zpr23-zcimp
*                           zelin = ls_current_zpr23-zelin
*                           zelfi = ls_current_zpr23-zelfi
*                           zperi = ls_current_zpr23-zperi.
*
*                IF sy-subrc <> 0.
*                  APPEND VALUE ty_zpr23_status_check(
*                    bukrs       = ls_current_zpr23-bukrs
*                    zccon       = ls_current_zpr23-zccon
*                    zcimp       = ls_current_zpr23-zcimp
*                    zelin       = ls_current_zpr23-zelin
*                    zelfi       = ls_current_zpr23-zelfi
*                    zperi       = ls_current_zpr23-zperi
*                    gjahr       = <ls_success_result>-gjahr
*                    zecon_field = lv_zecon_db_field
*                    zecef_field = lv_zecef_db_field ) TO lt_zpr23_status_check.
*                ENDIF.
*              ENDIF.
*            ENDIF.
*          ENDIF.
*
*          lv_success_count += lines( lt_result ).
*
*          READ TABLE lt_result INTO DATA(ls_success_message_result) WITH KEY success = abap_true.
*
*          DATA(lv_success_text) = COND string(
*            WHEN sy-subrc = 0
*            THEN ls_success_message_result-message_text
*            ELSE 'Contabilizzazione completata' ).
*            ELSE ' ' ).
*        if lv_success_text ne ' '.
*          APPEND VALUE #(
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-information
*                     text     = lv_success_text ) ) TO reported-/eacm/rzpren.
*        else.
*'Contabilizzazione completata'
*                APPEND VALUE #(
*                  %msg = new_message(
*                           id       = '/EACM/MSG_CONTRIB'
*                           number   = '001'
*                           severity = if_abap_behv_message=>severity-information )
*                ) TO reported-/eacm/rzpren.
*        endif.
*        CATCH /eacm/cx_eacm_posting INTO DATA(lx_posting).
*          lv_error_count += 1.
*
*          APPEND VALUE #(
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = lx_posting->mv_text ) ) TO reported-/eacm/rzpren.
*
*        CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
*          lv_error_count += 1.
*
*          APPEND VALUE #(
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = lx_dest->get_text( ) ) ) TO reported-/eacm/rzpren.
*
*        CATCH cx_web_http_client_error INTO DATA(lx_http).
*          lv_error_count += 1.
*
*          APPEND VALUE #(
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = lx_http->get_text( ) ) ) TO reported-/eacm/rzpren.
*      ENDTRY.
*    ENDLOOP.
*
*    IF lt_post_update IS NOT INITIAL.
*      MODIFY ENTITIES OF /EACM/R_ZPREN IN LOCAL MODE
*        ENTITY /eacm/rZpren
*        UPDATE FROM lt_post_update
*        FAILED DATA(lt_failed_post_update)
*        REPORTED DATA(lt_reported_post_update).
*
*      APPEND LINES OF lt_reported_post_update-/eacm/rzpren TO reported-/eacm/rzpren.
*
*      IF lt_failed_post_update-/eacm/rzpren IS NOT INITIAL.
*        lv_error_count += lines( lt_failed_post_update-/eacm/rzpren ).
*        APPEND VALUE #(
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = |Errore durante aggiornamento flag contabilizzazione: { lines( lt_failed_post_update-/eacm/rzpren ) } record.| ) )
*          TO reported-/eacm/rzpren.
*
*"Errore durante aggiornamento flag contabilizzazione: &1  record.
*        APPEND VALUE #(
*          %msg = new_message(
*                   id       = '/EACM/MSG_CONTRIB'
*                   number   = '002'
*                   v1       = lines( lt_failed_post_update-/eacm/rzpren )
*                   severity = if_abap_behv_message=>severity-error )
*        ) TO reported-/eacm/rzpren.
*        CLEAR lt_zpr23_status_check.
*      ENDIF.
*    ENDIF.
*
*    DATA lt_zpr23_coco_update TYPE TABLE FOR UPDATE /EACM/I_ZPR23.
*
*    LOOP AT lt_zpr23_status_check INTO DATA(ls_zpr23_check).
*      DATA(lv_no_cont) = abap_false.
*
*      SELECT *
*        FROM /eacm/zpren
*        WHERE bukrs = @ls_zpr23_check-bukrs
*          AND gjahr = @ls_zpr23_check-gjahr
*        INTO TABLE @DATA(lt_zpren_status).
*
*      LOOP AT lt_zpren_status ASSIGNING FIELD-SYMBOL(<ls_zpren_status>).
*        READ TABLE lt_post_update TRANSPORTING NO FIELDS
*          WITH KEY Bukrs = <ls_zpren_status>-bukrs
*                   Gjahr = <ls_zpren_status>-gjahr
*                   Lifnr = <ls_zpren_status>-lifnr
*                   Zcdaz = <ls_zpren_status>-zcdaz.
*
*        IF sy-subrc = 0.
*          ASSIGN COMPONENT ls_zpr23_check-zecon_field OF STRUCTURE <ls_zpren_status> TO FIELD-SYMBOL(<lv_posted_zecon>).
*          IF sy-subrc = 0.
*            <lv_posted_zecon> = 'C'.
*          ENDIF.
*        ENDIF.
*
*        ASSIGN COMPONENT ls_zpr23_check-zecon_field OF STRUCTURE <ls_zpren_status> TO FIELD-SYMBOL(<lv_status_zecon>).
*        IF sy-subrc <> 0.
*          CONTINUE.
*        ENDIF.
*
*        ASSIGN COMPONENT ls_zpr23_check-zecef_field OF STRUCTURE <ls_zpren_status> TO FIELD-SYMBOL(<lv_status_zecef>).
*        IF sy-subrc <> 0.
*          CONTINUE.
*        ENDIF.
*
*        IF <lv_status_zecon> IS INITIAL
*        AND <lv_status_zecef> <> 0.
*          lv_no_cont = abap_true.
*          EXIT.
*        ENDIF.
*      ENDLOOP.
*
*      IF lv_no_cont = abap_false.
*        APPEND VALUE #(
*          Bukrs = ls_zpr23_check-bukrs
*          Zccon = ls_zpr23_check-zccon
*          Zcimp = ls_zpr23_check-zcimp
*          Zelin = ls_zpr23_check-zelin
*          Zelfi = ls_zpr23_check-zelfi
*          Zperi = ls_zpr23_check-zperi
*          Zcoco = 'C'
*          %control-Zcoco = if_abap_behv=>mk-on ) TO lt_zpr23_coco_update.
*      ENDIF.
*    ENDLOOP.
*
*    IF lt_zpr23_coco_update IS NOT INITIAL.
*      MODIFY ENTITIES OF /EACM/I_ZPR23
*        ENTITY Zpr23
*        UPDATE FROM lt_zpr23_coco_update
*        FAILED DATA(lt_failed_zpr23_coco)
*        REPORTED DATA(lt_reported_zpr23_coco).
*
*      IF lt_failed_zpr23_coco-zpr23 IS NOT INITIAL.
*        lv_error_count += lines( lt_failed_zpr23_coco-zpr23 ).
*
*        APPEND VALUE #(
*          %msg = new_message(
*                   id       = '/EACM/MSG_CONTRIB'
*                   number   = '007'
*                   severity = if_abap_behv_message=>severity-error )
*        ) TO reported-/eacm/rzpren.
*      ENDIF.
*    ENDIF.
*
*    lv_info_text = |Esecuzione terminata. Documenti elaborati: { lv_success_count }, errori: { lv_error_count }.|.
*    APPEND VALUE #(
*      %msg = new_message_with_text(
*               severity = COND #( WHEN lv_error_count > 0
*                                   THEN if_abap_behv_message=>severity-warning
*                                   ELSE if_abap_behv_message=>severity-success )
*               text     = lv_info_text ) ) TO reported-/eacm/rzpren.
*
*Esecuzione terminata. Documenti elaborati: &1, errori: &2.
*    APPEND VALUE #(
*      %msg = new_message(
*               id       = '/EACM/MSG_CONTRIB'
*               number   = '003'
*               v1       = lv_success_count
*               v2       = lv_error_count
*               severity = COND #( WHEN lv_error_count > 0
*                                   THEN if_abap_behv_message=>severity-warning
*                                   ELSE if_abap_behv_message=>severity-success ) )
*    ) TO reported-/eacm/rzpren.
  ENDMETHOD.

METHOD calculateEnasarco.

  DATA(lo_calc) = NEW /eacm/cl_enasarco_calculation( ).

  DATA lt_update TYPE TABLE FOR UPDATE /EACM/R_ZPREN.
  DATA lt_create TYPE TABLE FOR CREATE /EACM/R_ZPREN.
  DATA lt_keys   TYPE TABLE FOR READ IMPORT /EACM/R_ZPREN.

  DATA lt_all_zpren TYPE STANDARD TABLE OF /eacm/zpren.
  DATA lt_all_zpr23 TYPE STANDARD TABLE OF /eacm/zpr23.


  DATA ls_update LIKE LINE OF lt_update.
  DATA ls_create LIKE LINE OF lt_create.
  DATA lv_month TYPE n LENGTH 2.
  DATA lv_quarter TYPE n LENGTH 1.
  DATA lv_first_month TYPE n LENGTH 2.
  DATA lv_last_month TYPE n LENGTH 2.
  DATA lv_sum_month TYPE n LENGTH 2.
  DATA lv_sum_zemat TYPE /eacm/zpren-zemat1.
  DATA lv_sum_zecca TYPE /eacm/zpren-zecca1.
  DATA lv_sum_zecef TYPE /eacm/zpren-zecef1.
  DATA lv_sum_zecag TYPE /eacm/zpren-zecag1.
  DATA lv_sum_zeccd TYPE /eacm/zpren-zeccd1.
  DATA lv_sum_zever TYPE /eacm/zpren-zever1.
  DATA lv_has_error TYPE abap_bool.
  DATA lv_zpren_exists TYPE abap_bool.
  DATA lv_cid_counter TYPE i.
  DATA ls_result_calc TYPE /eacm/cl_enasarco_calculation=>ty_result.


*lv_month = ls_key-%param-monat.
  LOOP AT keys INTO DATA(ls_key).
  "06.05.2026 mese: unico
    lv_month = ls_key-%param-monat.
    CLEAR ls_result_calc.

    TRY.
        ls_result_calc = lo_calc->calculate(
          is_selection = VALUE /eacm/cl_enasarco_calculation=>ty_selection(
            gjahr = ls_key-%param-gjahr
            monat = ls_key-%param-monat
            calculation_mode = 'M' " fisso mensile
            bukrs_range = VALUE #(
              ( sign = 'I' option = 'EQ' low = ls_key-%param-bukrs ) )
          )
          iv_test_mode = ls_key-%param-test_mode ).

      CATCH cx_root INTO DATA(lx_calc).
        lv_has_error = abap_true.

        APPEND VALUE #(
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text     = lx_calc->get_text( ) ) )
          TO reported-/eacm/rzpren.

        CONTINUE.
    ENDTRY.

    LOOP AT ls_result_calc-messages INTO DATA(ls_calc_msg).
      APPEND VALUE #(
        %msg = new_message_with_text(
          severity = SWITCH #( ls_calc_msg-type
            WHEN 'E' THEN if_abap_behv_message=>severity-error
            WHEN 'A' THEN if_abap_behv_message=>severity-error
            WHEN 'X' THEN if_abap_behv_message=>severity-error
            WHEN 'W' THEN if_abap_behv_message=>severity-warning
            WHEN 'S' THEN if_abap_behv_message=>severity-success
            WHEN 'I' THEN if_abap_behv_message=>severity-information
            ELSE if_abap_behv_message=>severity-information )
          text     = ls_calc_msg-text ) )
        TO reported-/eacm/rzpren.
    ENDLOOP.

    IF ls_result_calc-has_error = abap_true.
      lv_has_error = abap_true.

      IF ls_result_calc-messages IS INITIAL.
*        APPEND VALUE #(
*          %msg = new_message_with_text(
*            severity = if_abap_behv_message=>severity-error
*            text     = 'Calcolo ENASARCO terminato con errori.' ) )
*          TO reported-/eacm/rzpren.

*ENASARCO calculation completed with errors.
        APPEND VALUE #(
          %msg = new_message(
                   id       = '/EACM/MSG_CONTRIB'
                   number   = '004'
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-/eacm/rzpren.
      ENDIF.

      CONTINUE.
    ENDIF.

    IF ls_key-%param-test_mode = abap_true.
      CONTINUE.
    ENDIF.

    " Accumulo risultati
    APPEND LINES OF ls_result_calc-zpren_to_save TO lt_all_zpren.
    APPEND LINES OF ls_result_calc-zpr23_to_update TO lt_all_zpr23.

  ENDLOOP.

IF lv_has_error = abap_true.
  RETURN.
ENDIF.

LOOP AT lt_all_zpren INTO DATA(ls_zpren).

  CLEAR ls_update.

  ls_update-Bukrs = ls_zpren-bukrs.
  ls_update-Gjahr = ls_zpren-gjahr.
  ls_update-Lifnr = ls_zpren-lifnr.
  " Salvataggio per fornitore: ZCDAZ e NAME1 devono restare iniziali.
  CLEAR: ls_update-Zcdaz, ls_update-Name1.
*  ls_update-Zcdaz = ls_zpren-zcdaz.
*  ls_update-Name1 = ls_zpren-name1.
  ls_update-%control-Name1 = if_abap_behv=>mk-on.

  ls_update-Zwaer = ls_zpren-zwaer.
  ls_update-%control-Zwaer = if_abap_behv=>mk-on.

  ASSIGN COMPONENT |ZEMAT_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zemat>).
  ASSIGN COMPONENT |ZECCA_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zecca>).
  ASSIGN COMPONENT |ZECEF_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zecef>).
  ASSIGN COMPONENT |ZECAG_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zecag>).
  ASSIGN COMPONENT |ZECCD_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zeccd>).
  ASSIGN COMPONENT |ZEVER_{ lv_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<src_zever>).

  ASSIGN COMPONENT |Zemat{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zemat>) .
  ASSIGN COMPONENT |Zecca{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zecca>).
  ASSIGN COMPONENT |Zecef{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zecef>).
  ASSIGN COMPONENT |Zecag{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zecag>).
  ASSIGN COMPONENT |Zeccd{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zeccd>).
  ASSIGN COMPONENT |Zever{ lv_month }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_zever>).

  ASSIGN COMPONENT |Zemat{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zemat>).
  ASSIGN COMPONENT |Zecca{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zecca>).
  ASSIGN COMPONENT |Zecef{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zecef>).
  ASSIGN COMPONENT |Zecag{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zecag>).
  ASSIGN COMPONENT |Zeccd{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zeccd>).
  ASSIGN COMPONENT |Zever{ lv_month }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_zever>).

  IF <dst_zemat> IS ASSIGNED AND <src_zemat> IS ASSIGNED.
    <dst_zemat> = <src_zemat>.
    <ctrl_zemat> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_zecca> IS ASSIGNED AND <src_zecca> IS ASSIGNED.
    <dst_zecca> = <src_zecca>.
    <ctrl_zecca> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_zecef> IS ASSIGNED AND <src_zecef> IS ASSIGNED.
    <dst_zecef> = <src_zecef>.
    <ctrl_zecef> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_zecag> IS ASSIGNED AND <src_zecag> IS ASSIGNED.
    <dst_zecag> = <src_zecag>.
    <ctrl_zecag> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_zeccd> IS ASSIGNED AND <src_zeccd> IS ASSIGNED.
    <dst_zeccd> = <src_zeccd>.
    <ctrl_zeccd> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_zever> IS ASSIGNED AND <src_zever> IS ASSIGNED.
    <dst_zever> = <src_zever>.
    <ctrl_zever> = if_abap_behv=>mk-on.
  ENDIF.

  CASE lv_month.
    WHEN '01' OR '02' OR '03'.
      lv_quarter = '1'.
      lv_first_month = '01'.
      lv_last_month = '03'.
    WHEN '04' OR '05' OR '06'.
      lv_quarter = '2'.
      lv_first_month = '04'.
      lv_last_month = '06'.
    WHEN '07' OR '08' OR '09'.
      lv_quarter = '3'.
      lv_first_month = '07'.
      lv_last_month = '09'.
    WHEN '10' OR '11' OR '12'.
      lv_quarter = '4'.
      lv_first_month = '10'.
      lv_last_month = '12'.
  ENDCASE.

  CLEAR:
    lv_sum_zemat,
    lv_sum_zecca,
    lv_sum_zecef,
    lv_sum_zecag,
    lv_sum_zeccd,
    lv_sum_zever.

  lv_sum_month = lv_first_month.
  WHILE lv_sum_month <= lv_last_month.
    ASSIGN COMPONENT |ZEMAT_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zemat>).
    IF sy-subrc = 0.
      lv_sum_zemat += <sum_zemat>.
    ENDIF.

    ASSIGN COMPONENT |ZECCA_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zecca>).
    IF sy-subrc = 0.
      lv_sum_zecca += <sum_zecca>.
    ENDIF.

    ASSIGN COMPONENT |ZECEF_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zecef>).
    IF sy-subrc = 0.
      lv_sum_zecef += <sum_zecef>.
    ENDIF.

    ASSIGN COMPONENT |ZECAG_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zecag>).
    IF sy-subrc = 0.
      lv_sum_zecag += <sum_zecag>.
    ENDIF.

    ASSIGN COMPONENT |ZECCD_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zeccd>).
    IF sy-subrc = 0.
      lv_sum_zeccd += <sum_zeccd>.
    ENDIF.

    ASSIGN COMPONENT |ZEVER_{ lv_sum_month }| OF STRUCTURE ls_zpren TO FIELD-SYMBOL(<sum_zever>).
    IF sy-subrc = 0.
      lv_sum_zever += <sum_zever>.
    ENDIF.

    lv_sum_month += 1.
  ENDWHILE.

  ASSIGN COMPONENT |Zemat{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zemat>).
  ASSIGN COMPONENT |Zecca{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zecca>).
  ASSIGN COMPONENT |Zecef{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zecef>).
  ASSIGN COMPONENT |Zecag{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zecag>).
  ASSIGN COMPONENT |Zeccd{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zeccd>).
  ASSIGN COMPONENT |Zever{ lv_quarter }| OF STRUCTURE ls_update TO FIELD-SYMBOL(<dst_q_zever>).

  ASSIGN COMPONENT |Zemat{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zemat>).
  ASSIGN COMPONENT |Zecca{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zecca>).
  ASSIGN COMPONENT |Zecef{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zecef>).
  ASSIGN COMPONENT |Zecag{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zecag>).
  ASSIGN COMPONENT |Zeccd{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zeccd>).
  ASSIGN COMPONENT |Zever{ lv_quarter }| OF STRUCTURE ls_update-%control TO FIELD-SYMBOL(<ctrl_q_zever>).

  IF <dst_q_zemat> IS ASSIGNED.
    <dst_q_zemat> = lv_sum_zemat.
    <ctrl_q_zemat> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_q_zecca> IS ASSIGNED.
    <dst_q_zecca> = lv_sum_zecca.
    <ctrl_q_zecca> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_q_zecef> IS ASSIGNED.
    <dst_q_zecef> = lv_sum_zecef.
    <ctrl_q_zecef> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_q_zecag> IS ASSIGNED.
    <dst_q_zecag> = lv_sum_zecag.
    <ctrl_q_zecag> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_q_zeccd> IS ASSIGNED.
    <dst_q_zeccd> = lv_sum_zeccd.
    <ctrl_q_zeccd> = if_abap_behv=>mk-on.
  ENDIF.

  IF <dst_q_zever> IS ASSIGNED.
    <dst_q_zever> = lv_sum_zever.
    <ctrl_q_zever> = if_abap_behv=>mk-on.
  ENDIF.

  CLEAR lv_zpren_exists.
  SELECT SINGLE @abap_true
    FROM /eacm/zpren
    WHERE bukrs = @ls_zpren-bukrs
      AND gjahr = @ls_zpren-gjahr
      AND lifnr = @ls_zpren-lifnr
      AND zcdaz = @ls_zpren-zcdaz
    INTO @lv_zpren_exists.

  IF lv_zpren_exists = abap_true.
    APPEND ls_update TO lt_update.
  ELSE.
    CLEAR ls_create.
    MOVE-CORRESPONDING ls_update TO ls_create.
    lv_cid_counter += 1.

    ls_create-%cid = |ZPREN_{ lv_cid_counter }|.
    ls_create-%control-Bukrs = if_abap_behv=>mk-on.
    ls_create-%control-Gjahr = if_abap_behv=>mk-on.
    ls_create-%control-Lifnr = if_abap_behv=>mk-on.
    ls_create-%control-Zcdaz = if_abap_behv=>mk-on.
    ls_create-%control-Name1 = if_abap_behv=>mk-on.

    APPEND ls_create TO lt_create.
  ENDIF.

ENDLOOP.

IF lt_create IS NOT INITIAL.
  MODIFY ENTITIES OF /EACM/R_ZPREN IN LOCAL MODE
    ENTITY /eacm/rZpren
    CREATE FROM lt_create
    FAILED DATA(lt_failed_create)
    REPORTED DATA(lt_reported_create).

  APPEND LINES OF lt_reported_create-/eacm/rzpren TO reported-/eacm/rzpren.

  IF lt_failed_create-/eacm/rzpren IS NOT INITIAL.
*    APPEND VALUE #(
*      %msg = new_message_with_text(
*        severity = if_abap_behv_message=>severity-error
*        text     = |Errore durante la creazione di { lines( lt_failed_create-/eacm/rzpren ) } record ENASARCO.| ) )
*      TO reported-/eacm/rzpren.

*Error creating &1 ENASARCO record.
    APPEND VALUE #(
      %msg = new_message(
               id       = '/EACM/MSG_CONTRIB'
               number   = '005'
               v1       = lines( lt_failed_create-/eacm/rzpren )
               severity = if_abap_behv_message=>severity-error )
    ) TO reported-/eacm/rzpren.
    RETURN.
  ENDIF.
ENDIF.

IF lt_update IS NOT INITIAL.
  MODIFY ENTITIES OF /EACM/R_ZPREN IN LOCAL MODE
    ENTITY /eacm/rZpren
    UPDATE FROM lt_update
    FAILED DATA(lt_failed_update)
    REPORTED DATA(lt_reported_update).

  APPEND LINES OF lt_reported_update-/eacm/rzpren TO reported-/eacm/rzpren.

  IF lt_failed_update-/eacm/rzpren IS NOT INITIAL.
*    APPEND VALUE #(
*      %msg = new_message_with_text(
*        severity = if_abap_behv_message=>severity-error
*        text     = |Errore durante l'aggiornamento di { lines( lt_failed_update-/eacm/rzpren ) } record ENASARCO.| ) )
*      TO reported-/eacm/rzpren.

*Error updating &1 ENASARCO record.
        APPEND VALUE #(
          %msg = new_message(
                   id       = '/EACM/MSG_CONTRIB'
                   number   = '006'
                   v1       = lines( lt_failed_update-/eacm/rzpren )
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-/eacm/rzpren.
    RETURN.
  ENDIF.
ENDIF.

DATA lt_zpr23_update TYPE TABLE FOR UPDATE /EACM/I_ZPR23.
LOOP AT lt_all_zpr23 INTO DATA(ls_zpr23).

  APPEND VALUE #(
    Bukrs = ls_zpr23-bukrs

    Zccon = ls_zpr23-zccon
    Zcimp = ls_zpr23-zcimp
    Zcoco = ls_zpr23-zcoco
    Zelin = ls_zpr23-zelin
    Zelfi = ls_zpr23-zelfi
    Zperi = ls_zpr23-zperi

    %control-Zccon = if_abap_behv=>mk-on
    %control-Zcimp = if_abap_behv=>mk-on
    %control-Zcoco = if_abap_behv=>mk-on
    %control-Zelin = if_abap_behv=>mk-on
    %control-Zelfi = if_abap_behv=>mk-on
    %control-Zperi = if_abap_behv=>mk-on

  ) TO lt_zpr23_update.

ENDLOOP.

IF lt_zpr23_update IS NOT INITIAL.

    MODIFY ENTITIES OF /EACM/I_ZPR23 " IN LOCAL MODE
      ENTITY Zpr23
      UPDATE FROM lt_zpr23_update
      FAILED DATA(lt_failed_zpr23)
      REPORTED DATA(lt_reported_zpr23).

   IF lt_failed_zpr23-zpr23 IS NOT INITIAL.
*    APPEND VALUE #(
*      %msg = new_message_with_text(
*        severity = if_abap_behv_message=>severity-error
*        text     = 'Errore durante aggiornamento stato ZPR23.' ) )
*      TO reported-/eacm/rzpren.
*Error updating &1 ENASARCO record.
        APPEND VALUE #(
          %msg = new_message(
                   id       = '/EACM/MSG_CONTRIB'
                   number   = '007'
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-/eacm/rzpren.
    RETURN.
  ENDIF.
endif.

*APPEND VALUE #(
*  %msg = new_message_with_text(
*    severity = if_abap_behv_message=>severity-success
*    text     = 'Calcolo ENASARCO completato.' ) )
*  TO reported-/eacm/rzpren.

*Calcolo ENASARCO completato
    APPEND VALUE #(
      %msg = new_message(
               id       = '/EACM/MSG_CONTRIB'
               number   = '008'
               severity = if_abap_behv_message=>severity-success )
    ) TO reported-/eacm/rzpren.



ENDMETHOD.


ENDCLASS.

CLASS lsc_/EACM/R_ZPREN IMPLEMENTATION.
  METHOD save_modified.
    /eacm/cl_eacm_posting_request=>save_pending( ).
  ENDMETHOD.
ENDCLASS.




