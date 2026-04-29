*"* use this source file for your ABAP unit test classes

CLASS ltcl_determine_level DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA ms_rel TYPE zcl_cloudif_repo_lookup=>ty_release_entry.
    DATA ms_cls TYPE zcl_cloudif_repo_lookup=>ty_class_entry.

    METHODS level_a_released FOR TESTING.
    METHODS level_b_classic_api FOR TESTING.
    METHODS level_c_not_classified FOR TESTING.
    METHODS level_d_no_api FOR TESTING.
    METHODS no_level_not_exists FOR TESTING.
    METHODS level_a_takes_priority FOR TESTING.
    METHODS level_d_over_c FOR TESTING.
ENDCLASS.

CLASS zcl_cloudif_repo_lookup DEFINITION LOCAL FRIENDS ltcl_determine_level.

CLASS ltcl_determine_level IMPLEMENTATION.

  METHOD level_a_released.
    ms_rel-state = 'released'.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_true
      is_rel        = ms_rel
      iv_cls_found  = abap_false
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-a
      msg = |Expected Level A for released state| ).
  ENDMETHOD.

  METHOD level_b_classic_api.
    ms_cls-state = 'classicAPI'.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_false
      is_rel        = ms_rel
      iv_cls_found  = abap_true
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-b
      msg = |Expected Level B for classicAPI state| ).
  ENDMETHOD.

  METHOD level_c_not_classified.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_false
      is_rel        = ms_rel
      iv_cls_found  = abap_false
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-c
      msg = |Expected Level C when not classified but object exists| ).
  ENDMETHOD.

  METHOD level_d_no_api.
    ms_cls-state = 'noAPI'.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_false
      is_rel        = ms_rel
      iv_cls_found  = abap_true
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-d
      msg = |Expected Level D for noAPI state| ).
  ENDMETHOD.

  METHOD no_level_not_exists.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_false
      is_rel        = ms_rel
      iv_cls_found  = abap_false
      is_cls        = ms_cls
      iv_obj_exists = abap_false ).
    cl_abap_unit_assert=>assert_initial(
      act = lv_level
      msg = |Expected no level when object does not exist| ).
  ENDMETHOD.

  METHOD level_a_takes_priority.
    ms_rel-state = 'released'.
    ms_cls-state = 'classicAPI'.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_true
      is_rel        = ms_rel
      iv_cls_found  = abap_true
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-a
      msg = |Level A should take priority over Level B| ).
  ENDMETHOD.

  METHOD level_d_over_c.
    ms_cls-state = 'noAPI'.
    DATA(lv_level) = zcl_cloudif_repo_lookup=>determine_level(
      iv_rel_found  = abap_false
      is_rel        = ms_rel
      iv_cls_found  = abap_true
      is_cls        = ms_cls
      iv_obj_exists = abap_true ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_level
      exp = zcl_cloudif_repo_lookup=>c_level-d
      msg = |Level D (noAPI) should take priority over Level C| ).
  ENDMETHOD.

ENDCLASS.
