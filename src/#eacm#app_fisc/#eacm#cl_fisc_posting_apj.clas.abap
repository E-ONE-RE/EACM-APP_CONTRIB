CLASS /eacm/cl_fisc_posting_apj DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_apj_rt_run.
    INTERFACES if_apj_dt_defaults.

    DATA p_max TYPE i VALUE 20.
protected section.
private section.
ENDCLASS.



CLASS /EACM/CL_FISC_POSTING_APJ IMPLEMENTATION.


  METHOD if_apj_dt_defaults~fill_attribute_defaults.
    p_max = 300.
  ENDMETHOD.


  METHOD if_apj_rt_run~execute.
    NEW /eacm/cl_fisc_posting_worker( )->run_pending(
      iv_max_requests = p_max ).
  ENDMETHOD.
ENDCLASS.
