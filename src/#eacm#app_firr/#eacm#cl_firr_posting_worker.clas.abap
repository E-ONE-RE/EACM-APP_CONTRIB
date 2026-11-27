CLASS /eacm/cl_firr_posting_worker DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS run_pending
      IMPORTING iv_max_requests TYPE i DEFAULT 20.

protected section.
  PRIVATE SECTION.
    METHODS mark_unhandled_error
      IMPORTING
        is_status  TYPE /eacm/job_firr
        iv_message TYPE string.
ENDCLASS.



CLASS /EACM/CL_FIRR_POSTING_WORKER IMPLEMENTATION.


  METHOD run_pending.
    DATA lv_processed TYPE i.

    SELECT *
      FROM /eacm/job_firr
      WHERE status = 'I'
         OR status = 'E'
         OR status = 'W'
      ORDER BY changed_at, created_at
      INTO TABLE @DATA(lt_status).

    LOOP AT lt_status INTO DATA(ls_status).
      IF iv_max_requests > 0 AND lv_processed >= iv_max_requests.
        EXIT.
      ENDIF.

      TRY.
          NEW /eacm/cl_eacm_zprfirr_posting( )->process_status( ls_status ).
        CATCH cx_root INTO DATA(lx_error).
          mark_unhandled_error(
            is_status  = ls_status
            iv_message = lx_error->get_text( ) ).
      ENDTRY.
      lv_processed += 1.
    ENDLOOP.
  ENDMETHOD.


  METHOD mark_unhandled_error.
    DATA lv_now TYPE /eacm/job_firr-changed_at.
    GET TIME STAMP FIELD lv_now.

    SELECT SINGLE status
      FROM /eacm/job_firr
      WHERE bukrs     = @is_status-bukrs
        AND vkorg     = @is_status-vkorg
        AND gjahr     = @is_status-gjahr
        AND zcdaz     = @is_status-zcdaz
        AND period_no = @is_status-period_no
      INTO @DATA(lv_status).

    IF lv_status = 'W'.
      UPDATE /eacm/job_firr
        SET changed_by   = @sy-uname,
            changed_at   = @lv_now,
            last_message = @iv_message
        WHERE bukrs     = @is_status-bukrs
          AND vkorg     = @is_status-vkorg
          AND gjahr     = @is_status-gjahr
          AND zcdaz     = @is_status-zcdaz
          AND period_no = @is_status-period_no.
    ELSE.
      UPDATE /eacm/job_firr
        SET status       = 'E',
            changed_by   = @sy-uname,
            changed_at   = @lv_now,
            last_message = @iv_message
        WHERE bukrs     = @is_status-bukrs
          AND vkorg     = @is_status-vkorg
          AND gjahr     = @is_status-gjahr
          AND zcdaz     = @is_status-zcdaz
          AND period_no = @is_status-period_no
          AND status <> 'C'.
    ENDIF.
    COMMIT WORK AND WAIT.
  ENDMETHOD.
ENDCLASS.
