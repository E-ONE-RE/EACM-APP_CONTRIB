CLASS /eacm/cl_eacm_posting_apj DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_apj_rt_run.
    INTERFACES if_apj_dt_defaults.

    "! <p class="shorttext synchronized" lang="it">Numero massimo richieste</p>
    DATA p_max TYPE i VALUE 20.
ENDCLASS.



CLASS /EACM/CL_EACM_POSTING_APJ IMPLEMENTATION.


  METHOD if_apj_dt_defaults~fill_attribute_defaults.
    p_max = 20.
  ENDMETHOD.


  METHOD if_apj_rt_run~execute.
    NEW /eacm/cl_eacm_posting_worker( )->run_pending(
      iv_max_requests = p_max ).
  ENDMETHOD.
ENDCLASS.
