CLASS zcl_cloudif_repo_lookup DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_tadir_object TYPE c LENGTH 4.
    TYPES ty_tadir_objname TYPE c LENGTH 40.
    TYPES ty_edition TYPE c LENGTH 10.
    TYPES ty_state TYPE c LENGTH 20.
    TYPES ty_object_type TYPE c LENGTH 20.
    TYPES ty_object_key TYPE c LENGTH 120.
    TYPES ty_sw_component TYPE c LENGTH 30.
    TYPES ty_app_component TYPE c LENGTH 24.
    TYPES ty_succ_class TYPE c LENGTH 30.
    TYPES ty_level TYPE c LENGTH 1.

    CONSTANTS: BEGIN OF c_level,
                 a TYPE ty_level VALUE 'A',
                 b TYPE ty_level VALUE 'B',
                 c TYPE ty_level VALUE 'C',
                 d TYPE ty_level VALUE 'D',
               END OF c_level.

    TYPES: BEGIN OF ty_successor,
             tadirobject  TYPE ty_tadir_object,
             tadirobjname TYPE ty_tadir_objname,
             objecttype   TYPE ty_object_type,
             objectkey    TYPE ty_object_key,
           END OF ty_successor.
    TYPES ty_successors TYPE STANDARD TABLE OF ty_successor WITH EMPTY KEY.

    TYPES: BEGIN OF ty_release_entry,
             tadirobject             TYPE ty_tadir_object,
             tadirobjname            TYPE ty_tadir_objname,
             objecttype              TYPE ty_object_type,
             objectkey               TYPE ty_object_key,
             softwarecomponent       TYPE ty_sw_component,
             applicationcomponent    TYPE ty_app_component,
             state                   TYPE ty_state,
             successorclassification TYPE ty_succ_class,
             successorconceptname    TYPE string,
             successors              TYPE ty_successors,
           END OF ty_release_entry.
    TYPES ty_release_entries TYPE STANDARD TABLE OF ty_release_entry WITH EMPTY KEY.

    TYPES: BEGIN OF ty_release_json,
             formatversion      TYPE string,
             objectreleaseinfo  TYPE ty_release_entries,
           END OF ty_release_json.

    TYPES: BEGIN OF ty_class_entry,
             tadirobject          TYPE ty_tadir_object,
             tadirobjname         TYPE ty_tadir_objname,
             objecttype           TYPE ty_object_type,
             objectkey            TYPE ty_object_key,
             softwarecomponent    TYPE ty_sw_component,
             applicationcomponent TYPE ty_app_component,
             state                TYPE ty_state,
             labels               TYPE string_table,
             successors           TYPE ty_successors,
           END OF ty_class_entry.
    TYPES ty_class_entries TYPE STANDARD TABLE OF ty_class_entry WITH EMPTY KEY.

    TYPES: BEGIN OF ty_class_json,
             formatversion         TYPE string,
             objectclassifications TYPE ty_class_entries,
           END OF ty_class_json.

    TYPES: BEGIN OF ty_lookup_result,
             level                TYPE ty_level,
             object_exists        TYPE abap_bool,
             release_found        TYPE abap_bool,
             release_info         TYPE ty_release_entry,
             classification_found TYPE abap_bool,
             classification       TYPE ty_class_entry,
           END OF ty_lookup_result.

    "! Look up an ABAP object and determine its Clean Core Level.
    "! @parameter iv_object  | TADIR object type (CLAS, FUGR, FUNC, TABL, etc.)
    "! @parameter iv_name    | Object name or function name
    "! @parameter iv_edition | Edition: S4PUBLIC, S4PRIVATE, or BTP
    "! @parameter rs_result  | Lookup result with level and details
    CLASS-METHODS lookup
      IMPORTING iv_object        TYPE ty_tadir_object
                iv_name          TYPE ty_tadir_objname
                iv_edition       TYPE ty_edition DEFAULT 'S4PRIVATE'
      RETURNING VALUE(rs_result) TYPE ty_lookup_result.

  PRIVATE SECTION.
    TYPES ty_filename TYPE c LENGTH 80.

    CLASS-DATA gt_release_cache TYPE ty_release_entries.
    CLASS-DATA gt_class_cache TYPE ty_class_entries.
    CLASS-DATA gv_rel_cached_file TYPE ty_filename.
    CLASS-DATA gv_cls_cached_file TYPE ty_filename.

    CLASS-METHODS fetch_json
      IMPORTING iv_filename TYPE string
                iv_subfolder TYPE string OPTIONAL
      RETURNING VALUE(rv_json) TYPE string.

    CLASS-METHODS find_release
      IMPORTING iv_object TYPE ty_tadir_object
                iv_name   TYPE ty_tadir_objname
      EXPORTING ev_found  TYPE abap_bool
                es_result TYPE ty_release_entry.

    CLASS-METHODS find_classification
      IMPORTING iv_object TYPE ty_tadir_object
                iv_name   TYPE ty_tadir_objname
      EXPORTING ev_found  TYPE abap_bool
                es_result TYPE ty_class_entry.

    CLASS-METHODS determine_level
      IMPORTING iv_rel_found  TYPE abap_bool
                is_rel        TYPE ty_release_entry
                iv_cls_found  TYPE abap_bool
                is_cls        TYPE ty_class_entry
                iv_obj_exists TYPE abap_bool
      RETURNING VALUE(rv_level) TYPE ty_level.

    CLASS-METHODS check_object_exists
      IMPORTING iv_object TYPE ty_tadir_object
                iv_name   TYPE ty_tadir_objname
      RETURNING VALUE(rv_exists) TYPE abap_bool.

ENDCLASS.


CLASS zcl_cloudif_repo_lookup IMPLEMENTATION.

  METHOD lookup.
    DATA lv_rel_file TYPE ty_filename.
    DATA lv_cls_file TYPE ty_filename.
    DATA lv_json TYPE string.
    DATA ls_rel_json TYPE ty_release_json.
    DATA ls_cls_json TYPE ty_class_json.

    " Determine release info filename
    CASE iv_edition.
      WHEN 'S4PUBLIC'.
        lv_rel_file = 'objectReleaseInfoLatest.json'.
      WHEN 'S4PRIVATE'.
        lv_rel_file = 'objectReleaseInfo_PCELatest.json'.
      WHEN 'BTP'.
        lv_rel_file = 'objectReleaseInfo_BTPLatest.json'.
      WHEN OTHERS.
        lv_rel_file = 'objectReleaseInfo_PCELatest.json'.
    ENDCASE.

    " Load release info if not cached
    IF gv_rel_cached_file <> lv_rel_file.
      lv_json = fetch_json( iv_filename = CONV string( lv_rel_file ) ).
      IF lv_json IS NOT INITIAL.
        /ui2/cl_json=>deserialize( EXPORTING json = lv_json
                                   CHANGING  data = ls_rel_json ).
        gt_release_cache = ls_rel_json-objectreleaseinfo.
        gv_rel_cached_file = lv_rel_file.
      ENDIF.
    ENDIF.

    " Load classification if not cached
    lv_cls_file = 'objectClassifications_SAP.json'.
    IF gv_cls_cached_file <> lv_cls_file.
      lv_json = fetch_json( iv_filename = CONV string( lv_cls_file ) ).
      IF lv_json IS NOT INITIAL.
        /ui2/cl_json=>deserialize( EXPORTING json = lv_json
                                   CHANGING  data = ls_cls_json ).
        gt_class_cache = ls_cls_json-objectclassifications.
        gv_cls_cached_file = lv_cls_file.
      ENDIF.
    ENDIF.

    " Find entries
    find_release(
      EXPORTING iv_object = iv_object iv_name = iv_name
      IMPORTING ev_found = rs_result-release_found es_result = rs_result-release_info ).

    find_classification(
      EXPORTING iv_object = iv_object iv_name = iv_name
      IMPORTING ev_found = rs_result-classification_found es_result = rs_result-classification ).

    " Check if object exists in system
    rs_result-object_exists = check_object_exists( iv_object = iv_object iv_name = iv_name ).

    " Determine Clean Core Level
    rs_result-level = determine_level(
      iv_rel_found  = rs_result-release_found
      is_rel        = rs_result-release_info
      iv_cls_found  = rs_result-classification_found
      is_cls        = rs_result-classification
      iv_obj_exists = rs_result-object_exists ).
  ENDMETHOD.


  METHOD determine_level.
    IF iv_rel_found = abap_true AND is_rel-state = 'released'.
      rv_level = c_level-a.
      RETURN.
    ENDIF.

    IF iv_cls_found = abap_true AND is_cls-state = 'classicAPI'.
      rv_level = c_level-b.
      RETURN.
    ENDIF.

    IF iv_cls_found = abap_true AND is_cls-state = 'noAPI'.
      rv_level = c_level-d.
      RETURN.
    ENDIF.

    IF iv_obj_exists = abap_true.
      rv_level = c_level-c.
    ELSE.
      CLEAR rv_level.
    ENDIF.
  ENDMETHOD.


  METHOD check_object_exists.
    DATA lv_funcname TYPE rs38l_fnam.
    DATA lv_dummy    TYPE tadir-object.

    SELECT SINGLE object FROM tadir
      WHERE pgmid    = 'R3TR'
        AND object   = @iv_object
        AND obj_name = @iv_name
      INTO @lv_dummy.
    IF sy-subrc = 0.
      rv_exists = abap_true.
      RETURN.
    ENDIF.

    IF iv_object = 'FUGR' OR iv_object = 'FUNC'.
      lv_funcname = iv_name.
      SELECT SINGLE funcname FROM tfdir
        WHERE funcname = @lv_funcname
        INTO @lv_funcname.
      IF sy-subrc = 0.
        rv_exists = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    rv_exists = abap_false.
  ENDMETHOD.


  METHOD find_release.
    ev_found = abap_false.

    LOOP AT gt_release_cache INTO es_result
      WHERE tadirobject = iv_object AND tadirobjname = iv_name.
      ev_found = abap_true.
      EXIT.
    ENDLOOP.
    IF ev_found = abap_true. RETURN. ENDIF.

    LOOP AT gt_release_cache INTO es_result
      WHERE objecttype = iv_object AND objectkey = iv_name.
      ev_found = abap_true.
      EXIT.
    ENDLOOP.
    IF ev_found = abap_true. RETURN. ENDIF.

    IF iv_object = 'FUGR' OR iv_object = 'FUNC'.
      LOOP AT gt_release_cache INTO es_result
        WHERE objecttype = 'FUNC' AND objectkey = iv_name.
        ev_found = abap_true.
        EXIT.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD find_classification.
    ev_found = abap_false.

    LOOP AT gt_class_cache INTO es_result
      WHERE tadirobject = iv_object AND tadirobjname = iv_name.
      ev_found = abap_true.
      EXIT.
    ENDLOOP.
    IF ev_found = abap_true. RETURN. ENDIF.

    LOOP AT gt_class_cache INTO es_result
      WHERE objecttype = iv_object AND objectkey = iv_name.
      ev_found = abap_true.
      EXIT.
    ENDLOOP.
    IF ev_found = abap_true. RETURN. ENDIF.

    IF iv_object = 'FUGR' OR iv_object = 'FUNC'.
      LOOP AT gt_class_cache INTO es_result
        WHERE objecttype = 'FUNC' AND objectkey = iv_name.
        ev_found = abap_true.
        EXIT.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD fetch_json.
    DATA lo_client TYPE REF TO if_http_client.
    DATA lv_url TYPE string.
    DATA lv_code TYPE i.

    lv_url = 'https://raw.githubusercontent.com/SAP/abap-atc-cr-cv-s4hc/main/src/'.
    IF iv_subfolder IS NOT INITIAL.
      lv_url = lv_url && iv_subfolder && '/'.
    ENDIF.
    lv_url = lv_url && iv_filename.

    cl_http_client=>create_by_url(
      EXPORTING url    = lv_url
      IMPORTING client = lo_client
      EXCEPTIONS OTHERS = 4 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    lo_client->request->set_method( if_http_request=>co_request_method_get ).
    lo_client->send( EXCEPTIONS OTHERS = 4 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      RETURN.
    ENDIF.

    lo_client->receive( EXCEPTIONS OTHERS = 4 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      RETURN.
    ENDIF.

    lo_client->response->get_status( IMPORTING code = lv_code ).
    IF lv_code = 200.
      rv_json = lo_client->response->get_cdata( ).
    ENDIF.
    lo_client->close( ).
  ENDMETHOD.

ENDCLASS.
