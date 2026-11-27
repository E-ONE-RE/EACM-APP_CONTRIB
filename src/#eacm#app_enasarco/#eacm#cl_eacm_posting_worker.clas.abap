CLASS /eacm/cl_eacm_posting_worker DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS run_pending
      IMPORTING
        iv_max_requests TYPE i DEFAULT 20.

  PRIVATE SECTION.
    METHODS process_status
      IMPORTING
        is_status TYPE /eacm/zpstato.
ENDCLASS.



CLASS /EACM/CL_EACM_POSTING_WORKER IMPLEMENTATION.


  METHOD run_pending.
    DATA lv_processed TYPE i.

    SELECT *
      FROM /eacm/zpstato
      WHERE status = 'I'
         OR status = 'E'
         OR status = 'W'
      ORDER BY changed_at, created_at
      INTO TABLE @DATA(lt_status).

    LOOP AT lt_status INTO DATA(ls_status).
      IF iv_max_requests > 0 AND lv_processed >= iv_max_requests.
        EXIT.
      ENDIF.

      process_status( ls_status ).
      lv_processed += 1.
    ENDLOOP.
  ENDMETHOD.


  METHOD process_status.
    DATA lv_now TYPE /eacm/zpstato-changed_at.

    TRY.
        DATA(lo_job) = NEW /eacm/cl_eacm_posting_job( ).
        DATA(lt_result) = lo_job->run(
          is_selection = VALUE /eacm/cl_eacm_zpren_posting_tm=>ty_selection(
            bukrs    = is_status-bukrs
            bldat    = is_status-bldat
            budat    = is_status-budat
            blart    = is_status-blart
            zcdaz    = is_status-post_zcdaz
            ztpag    = is_status-ztpag
            lifnr    = is_status-lifnr
            monat    = is_status-monat
            pa_fratt = is_status-pa_fratt
            p_zuonr  = is_status-p_zuonr
            kokrs    = is_status-kokrs
            pa_test  = is_status-pa_test )
          iv_flush_api_log       = abap_true
          iv_commit_each_success = abap_true ).

      CATCH /eacm/cx_eacm_posting INTO DATA(lx_posting).
        GET TIME STAMP FIELD lv_now.

        UPDATE /eacm/zpstato
          SET status       = 'E',
              changed_by   = @sy-uname,
              changed_at   = @lv_now,
              last_message = @lx_posting->mv_text
          WHERE bukrs = @is_status-bukrs
            AND gjahr = @is_status-gjahr
            AND lifnr = @is_status-lifnr
            AND monat = @is_status-monat.

        COMMIT WORK AND WAIT.

      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        DATA(lv_dest_message) = lx_dest->get_text( ).
        GET TIME STAMP FIELD lv_now.

        UPDATE /eacm/zpstato
          SET status       = 'E',
              changed_by   = @sy-uname,
              changed_at   = @lv_now,
              last_message = @lv_dest_message
          WHERE bukrs = @is_status-bukrs
            AND gjahr = @is_status-gjahr
            AND lifnr = @is_status-lifnr
            AND monat = @is_status-monat.

        COMMIT WORK AND WAIT.

      CATCH cx_web_http_client_error INTO DATA(lx_http).
        DATA(lv_http_message) = lx_http->get_text( ).
        GET TIME STAMP FIELD lv_now.

        UPDATE /eacm/zpstato
          SET status       = 'E',
              changed_by   = @sy-uname,
              changed_at   = @lv_now,
              last_message = @lv_http_message
          WHERE bukrs = @is_status-bukrs
            AND gjahr = @is_status-gjahr
            AND lifnr = @is_status-lifnr
            AND monat = @is_status-monat.

        COMMIT WORK AND WAIT.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
