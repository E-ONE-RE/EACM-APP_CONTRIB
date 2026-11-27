CLASS /eacm/cx_eacm_posting DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    DATA mv_text TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        iv_text TYPE string.

    " The text given at raise time is the whole point of this exception. Without these
    " redefinitions GET_TEXT fell back to the generic CX_ROOT text ("An exception was
    " raised.") and every caller logged that instead of the real reason.
    METHODS if_message~get_text REDEFINITION.
    METHODS if_message~get_longtext REDEFINITION.
protected section.
private section.
ENDCLASS.



CLASS /EACM/CX_EACM_POSTING IMPLEMENTATION.


  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( ).
    mv_text = iv_text.
  ENDMETHOD.


  METHOD if_message~get_text.
    result = COND #( WHEN mv_text IS NOT INITIAL
                     THEN mv_text
                     ELSE super->if_message~get_text( ) ).
  ENDMETHOD.


  METHOD if_message~get_longtext.
    result = COND #( WHEN mv_text IS NOT INITIAL
                     THEN mv_text
                     ELSE super->if_message~get_longtext( preserve_newlines ) ).
  ENDMETHOD.
ENDCLASS.
