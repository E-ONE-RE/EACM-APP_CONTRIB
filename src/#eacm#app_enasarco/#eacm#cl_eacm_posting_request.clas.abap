CLASS /eacm/cl_eacm_posting_request DEFINITION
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

    TYPES tt_selection TYPE STANDARD TABLE OF /eacm/cl_eacm_zpren_posting_tm=>ty_selection WITH EMPTY KEY.

    CLASS-METHODS enqueue
      IMPORTING
        is_selection    TYPE /eacm/cl_eacm_zpren_posting_tm=>ty_selection
      RETURNING
        VALUE(rv_count) TYPE i
      RAISING
        /eacm/cx_eacm_posting.

    CLASS-METHODS save_pending.

    CLASS-METHODS clear_pending.

    CLASS-METHODS schedule_processing_job
      IMPORTING
        iv_delay_seconds TYPE i DEFAULT 30
      RETURNING
        VALUE(rs_result) TYPE ty_schedule_result
      RAISING
        /eacm/cx_eacm_posting.

  PRIVATE SECTION.
    CLASS-DATA gt_pending_selection TYPE tt_selection.
ENDCLASS.



CLASS /EACM/CL_EACM_POSTING_REQUEST IMPLEMENTATION.


  METHOD enqueue.
    DATA(lo_service) = NEW /eacm/cl_eacm_zpren_posting_tm( ).

    rv_count = lo_service->count_status_requests( is_selection ).

    IF rv_count > 0.
      APPEND is_selection TO gt_pending_selection.
    ENDIF.
  ENDMETHOD.


  METHOD save_pending.
    DATA lt_pending_selection TYPE tt_selection.
    DATA lv_enqueued_count TYPE i.

    lt_pending_selection = gt_pending_selection.
    CLEAR gt_pending_selection.

    IF lt_pending_selection IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        LOOP AT lt_pending_selection INTO DATA(ls_selection).
          DATA(lo_service) = NEW /eacm/cl_eacm_zpren_posting_tm( ).
          lv_enqueued_count += lo_service->enqueue_status_requests( ls_selection ).
        ENDLOOP.

        IF lv_enqueued_count > 0.
          schedule_processing_job( iv_delay_seconds = 30 ).
        ENDIF.

      CATCH /eacm/cx_eacm_posting.
        CLEAR gt_pending_selection.
    ENDTRY.
  ENDMETHOD.


  METHOD clear_pending.
    CLEAR gt_pending_selection.
  ENDMETHOD.


  METHOD schedule_processing_job.
    CONSTANTS lc_template_name TYPE cl_apj_rt_api=>ty_template_name VALUE '/EACM/APJT_ENAS_POST'.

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
            iv_job_text          = 'Contabilizzazione ENASARCO'
            is_start_info        = ls_start_info
          IMPORTING
            ev_jobname           = rs_result-jobname
            ev_jobcount          = rs_result-jobcount ).

        rs_result-start_at = lv_start_at.

      CATCH cx_root INTO DATA(lx_error).
        RAISE EXCEPTION TYPE /eacm/cx_eacm_posting
          EXPORTING
            iv_text = |Errore pianificazione Application Job ENASARCO: { lx_error->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
