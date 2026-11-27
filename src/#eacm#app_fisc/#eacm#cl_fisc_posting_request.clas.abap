CLASS /eacm/cl_fisc_posting_request DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_schedule_result,
        jobname  TYPE cl_apj_rt_api=>ty_jobname,
        jobcount TYPE cl_apj_rt_api=>ty_jobcount,
        start_at TYPE timestampl,
      END OF ty_schedule_result.

    TYPES tt_selection TYPE STANDARD TABLE OF /eacm/cl_fisc_posting=>ty_selection WITH EMPTY KEY.

    CLASS-METHODS enqueue
      IMPORTING is_selection TYPE /eacm/cl_fisc_posting=>ty_selection
      RETURNING VALUE(rv_count) TYPE i
      RAISING /eacm/cx_eacm_posting.

    CLASS-METHODS save_pending.

    CLASS-METHODS clear_pending.

    CLASS-METHODS schedule_processing_job
      IMPORTING iv_delay_seconds TYPE i DEFAULT 30
      RETURNING VALUE(rs_result) TYPE ty_schedule_result
      RAISING /eacm/cx_eacm_posting.

protected section.
  PRIVATE SECTION.
    CLASS-DATA gt_pending_selection TYPE tt_selection.
ENDCLASS.



CLASS /EACM/CL_FISC_POSTING_REQUEST IMPLEMENTATION.


  METHOD enqueue.
    DATA(lo_service) = NEW /eacm/cl_fisc_posting( ).

    rv_count = lo_service->count_status_requests( is_selection ).

    IF rv_count > 0.
      APPEND is_selection TO gt_pending_selection.
    ENDIF.
  ENDMETHOD.


  METHOD save_pending.
    DATA lt_pending_selection TYPE tt_selection.
    DATA ls_selection TYPE /eacm/cl_fisc_posting=>ty_selection.
    DATA lv_enqueued_count TYPE i.
    DATA lv_schedule_message TYPE string.
    DATA lv_error_message TYPE string.

    lt_pending_selection = gt_pending_selection.
    CLEAR gt_pending_selection.

    IF lt_pending_selection IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        LOOP AT lt_pending_selection INTO ls_selection.
          DATA(lo_service) = NEW /eacm/cl_fisc_posting( ).
          lv_enqueued_count += lo_service->enqueue_status_requests( ls_selection ).
        ENDLOOP.

        IF lv_enqueued_count > 0.
          DATA(ls_schedule_result) = schedule_processing_job( iv_delay_seconds = 30 ).
          lv_schedule_message =
            |Application Job FISC schedulato: { ls_schedule_result-jobname }/{ ls_schedule_result-jobcount }|.

          LOOP AT lt_pending_selection INTO ls_selection.
            DATA(lo_message_service) = NEW /eacm/cl_fisc_posting( ).
            lo_message_service->update_status_schedule_message(
              is_selection = ls_selection
              iv_message   = lv_schedule_message ).
          ENDLOOP.
        ENDIF.

      CATCH /eacm/cx_eacm_posting INTO DATA(lx_posting).
        lv_error_message = lx_posting->mv_text.

        LOOP AT lt_pending_selection INTO ls_selection.
          DATA(lo_error_service) = NEW /eacm/cl_fisc_posting( ).
          lo_error_service->update_status_schedule_message(
            is_selection = ls_selection
            iv_message   = lv_error_message
            iv_status    = 'E' ).
        ENDLOOP.

      CATCH cx_root INTO DATA(lx_error).
        lv_error_message = lx_error->get_text( ).

        LOOP AT lt_pending_selection INTO ls_selection.
          DATA(lo_root_error_service) = NEW /eacm/cl_fisc_posting( ).
          lo_root_error_service->update_status_schedule_message(
            is_selection = ls_selection
            iv_message   = lv_error_message
            iv_status    = 'E' ).
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.


  METHOD clear_pending.
    CLEAR gt_pending_selection.
  ENDMETHOD.


  METHOD schedule_processing_job.
    CONSTANTS lc_template_name TYPE cl_apj_rt_api=>ty_template_name VALUE '/EACM/APJT_FISC_POST'.

    DATA ls_start_info TYPE cl_apj_rt_api=>ty_start_info.
    DATA lv_start_at TYPE timestampl.

    TRY.
        GET TIME STAMP FIELD lv_start_at.
        lv_start_at = cl_abap_tstmp=>add(
          tstmp = lv_start_at
          secs  = iv_delay_seconds ).

        ls_start_info-timestamp = lv_start_at.

        cl_apj_rt_api=>schedule_job(
          EXPORTING
            iv_job_template_name = lc_template_name
            iv_job_text          = 'Contabilizzazione FISC'
            is_start_info        = ls_start_info
          IMPORTING
            ev_jobname           = rs_result-jobname
            ev_jobcount          = rs_result-jobcount ).

        rs_result-start_at = lv_start_at.

      CATCH cx_root INTO DATA(lx_error).
        RAISE EXCEPTION TYPE /eacm/cx_eacm_posting
          EXPORTING
            iv_text = |Errore pianificazione Application Job FISC: { lx_error->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
