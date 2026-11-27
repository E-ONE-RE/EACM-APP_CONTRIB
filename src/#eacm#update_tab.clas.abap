CLASS /eacm/update_tab DEFINITION

  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS /EACM/UPDATE_TAB IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
*UPDATE /EACM/ZPRDP SET vbeln = '0000019805'  WHERE vbeln = '19805'.
UPDATE /EACM/job_balprv set status = 'W' WHERE bukrs = '9730' .


*    DELETE FROM /EACM/ZPREN. "#EC CI_NOWHERE
*    DELETE FROM /EACM/ZPREN_d . "#EC CI_NOWHERE
*
    out->write( |Modifiche effettuate| ).

  ENDMETHOD.
ENDCLASS.
