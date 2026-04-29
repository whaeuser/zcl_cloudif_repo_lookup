*&---------------------------------------------------------------------*
*& Report ZCLOUD_REPO_LOOKUP
*&---------------------------------------------------------------------*
*& Lookup release info and classification for an ABAP object
*& from the Cloudification Repository JSON data.
*&---------------------------------------------------------------------*
REPORT zcloud_repo_lookup.

TYPES: BEGIN OF ty_value_entry,
         key  TYPE char10,
         text TYPE char40,
       END OF ty_value_entry.

DATA gt_editions TYPE TABLE OF ty_value_entry.
DATA gt_objects  TYPE TABLE OF ty_value_entry.

PARAMETERS:
  p_obj   TYPE zcl_cloudif_repo_lookup=>ty_tadir_object DEFAULT 'FUNC' OBLIGATORY,
  p_name  TYPE zcl_cloudif_repo_lookup=>ty_tadir_objname OBLIGATORY,
  p_edit  TYPE zcl_cloudif_repo_lookup=>ty_edition DEFAULT 'S4PRIVATE' OBLIGATORY.

SELECTION-SCREEN COMMENT /1(60) t_info.

INITIALIZATION.
  t_info = 'Clean Core Level Lookup (SAP Cloudification Repository)'.

  %_p_obj_%_app_%-text  = 'Object Type'.
  %_p_name_%_app_%-text = 'Object Name'.
  %_p_edit_%_app_%-text = 'Edition'.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_edit.
  gt_editions = VALUE #(
    ( key = 'S4PRIVATE' text = 'S/4HANA Private Cloud' )
    ( key = 'S4PUBLIC'  text = 'S/4HANA Public Cloud' ) ).
  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield    = 'KEY'
      dynpprog    = sy-repid
      dynpnr      = sy-dynnr
      dynprofield = 'P_EDIT'
      value_org   = 'S'
    TABLES
      value_tab   = gt_editions.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_obj.
  gt_objects = VALUE #(
    ( key = 'CLAS' text = 'Class' )
    ( key = 'FUNC' text = 'Function Module' )
    ( key = 'INTF' text = 'Interface' )
    ( key = 'PROG' text = 'Program' ) ).
  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield    = 'KEY'
      dynpprog    = sy-repid
      dynpnr      = sy-dynnr
      dynprofield = 'P_OBJ'
      value_org   = 'S'
    TABLES
      value_tab   = gt_objects.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_name.
  DATA lt_names TYPE TABLE OF ty_value_entry.

  CASE p_obj.
    WHEN 'FUNC'.
      SELECT funcname AS key, funcname AS text
        FROM tfdir
        INTO CORRESPONDING FIELDS OF TABLE @lt_names
        UP TO 500 ROWS.
    WHEN OTHERS.
      SELECT obj_name AS key, obj_name AS text
        FROM tadir
        WHERE pgmid  = 'R3TR'
          AND object = @p_obj
        INTO CORRESPONDING FIELDS OF TABLE @lt_names
        UP TO 500 ROWS.
  ENDCASE.

  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield    = 'KEY'
      dynpprog    = sy-repid
      dynpnr      = sy-dynnr
      dynprofield = 'P_NAME'
      value_org   = 'S'
    TABLES
      value_tab   = lt_names.

START-OF-SELECTION.

  DATA(ls_result) = zcl_cloudif_repo_lookup=>lookup(
    iv_object  = p_obj
    iv_name    = p_name
    iv_edition = p_edit ).

  " --- Output Level ---
  WRITE: / '=== Clean Core Level ==='.
  IF ls_result-level IS INITIAL.
    WRITE: / 'Object does not exist in system' COLOR COL_NEGATIVE.
  ELSE.
    CASE ls_result-level.
      WHEN zcl_cloudif_repo_lookup=>c_level-a.
        WRITE: / 'Level:             ' COLOR COL_POSITIVE, 'A - Released API'.
      WHEN zcl_cloudif_repo_lookup=>c_level-b.
        WRITE: / 'Level:             ' COLOR COL_POSITIVE, 'B - Classic API'.
      WHEN zcl_cloudif_repo_lookup=>c_level-c.
        WRITE: / 'Level:             ' COLOR COL_TOTAL, 'C - Not classified'.
      WHEN zcl_cloudif_repo_lookup=>c_level-d.
        WRITE: / 'Level:             ' COLOR COL_NEGATIVE, 'D - No API'.
    ENDCASE.
  ENDIF.
  ULINE.

  " --- Release Info ---
  WRITE: / '=== Release Info ==='.
  IF ls_result-release_found = abap_true.
    WRITE: / 'TADIR Object:      ', ls_result-release_info-tadirobject.
    WRITE: / 'TADIR ObjName:     ', ls_result-release_info-tadirobjname.
    WRITE: / 'Object Type:       ', ls_result-release_info-objecttype.
    WRITE: / 'Object Key:        ', ls_result-release_info-objectkey.
    WRITE: / 'SW Component:      ', ls_result-release_info-softwarecomponent.
    WRITE: / 'Appl. Component:   ', ls_result-release_info-applicationcomponent.
    WRITE: / 'State:             ', ls_result-release_info-state.
    IF ls_result-release_info-successorclassification IS NOT INITIAL.
      WRITE: / 'Successor Type:    ', ls_result-release_info-successorclassification.
    ENDIF.
    IF ls_result-release_info-successorconceptname IS NOT INITIAL.
      WRITE: / 'Concept Name:      ', ls_result-release_info-successorconceptname.
    ENDIF.
    IF ls_result-release_info-successors IS NOT INITIAL.
      WRITE: / 'Successors:'.
      LOOP AT ls_result-release_info-successors INTO DATA(ls_succ).
        WRITE: / '  ->', ls_succ-objecttype, ls_succ-objectkey.
      ENDLOOP.
    ENDIF.
  ELSE.
    WRITE: / 'Not found in release info'.
  ENDIF.

  " --- Classification ---
  WRITE: / ' '.
  WRITE: / '=== Classification ==='.
  IF ls_result-classification_found = abap_true.
    WRITE: / 'TADIR Object:      ', ls_result-classification-tadirobject.
    WRITE: / 'TADIR ObjName:     ', ls_result-classification-tadirobjname.
    WRITE: / 'Object Type:       ', ls_result-classification-objecttype.
    WRITE: / 'Object Key:        ', ls_result-classification-objectkey.
    WRITE: / 'SW Component:      ', ls_result-classification-softwarecomponent.
    WRITE: / 'Appl. Component:   ', ls_result-classification-applicationcomponent.
    WRITE: / 'State:             ', ls_result-classification-state.
    IF ls_result-classification-labels IS NOT INITIAL.
      WRITE: / 'Labels:'.
      LOOP AT ls_result-classification-labels INTO DATA(lv_label).
        WRITE: / '  *', lv_label.
      ENDLOOP.
    ENDIF.
    IF ls_result-classification-successors IS NOT INITIAL.
      WRITE: / 'Successors:'.
      LOOP AT ls_result-classification-successors INTO DATA(ls_cls_succ).
        WRITE: / '  ->', ls_cls_succ-objecttype, ls_cls_succ-objectkey.
      ENDLOOP.
    ENDIF.
  ELSE.
    WRITE: / 'Not found in classifications'.
  ENDIF.
