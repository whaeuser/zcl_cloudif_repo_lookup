CLASS zcl_report_runner DEFINITION PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_extension.

  PRIVATE SECTION.
    METHODS set_cors_headers
      IMPORTING io_response TYPE REF TO if_http_response.

    METHODS get_report_lines
      IMPORTING iv_report  TYPE syrepid
                it_seltab  TYPE rsparams_tt
      EXPORTING et_lines   TYPE string_table
                ev_rc      TYPE sysubrc.

    METHODS parse_query_string
      IMPORTING iv_query  TYPE string
      EXPORTING et_params TYPE tihttpnvp.
ENDCLASS.

CLASS zcl_report_runner IMPLEMENTATION.

  METHOD if_http_extension~handle_request.
    DATA: lt_seltab   TYPE rsparams_tt,
          ls_param    TYPE rsparams,
          lt_lines    TYPE string_table,
          lv_rc       TYPE sysubrc,
          lv_report   TYPE syrepid,
          lv_json     TYPE string,
          lt_fields   TYPE tihttpnvp.

    DATA(lo_request)  = server->request.
    DATA(lo_response) = server->response.

    set_cors_headers( lo_response ).

    " Handle CORS preflight
    IF lo_request->get_header_field( '~request_method' ) = 'OPTIONS'.
      lo_response->set_status( code = 200 reason = 'OK' ).
      RETURN.
    ENDIF.

    " Get query string and parse parameters
    DATA(lv_query) = lo_request->get_header_field( '~query_string' ).
    parse_query_string( EXPORTING iv_query = lv_query
                        IMPORTING et_params = lt_fields ).

    " Get report name
    READ TABLE lt_fields INTO DATA(ls_report) WITH KEY name = 'report'.
    IF sy-subrc <> 0.
      READ TABLE lt_fields INTO ls_report WITH KEY name = 'REPORT'.
    ENDIF.
    IF sy-subrc = 0.
      lv_report = ls_report-value.
    ENDIF.
    TRANSLATE lv_report TO UPPER CASE.

    IF lv_report IS INITIAL.
      lo_response->set_status( code = 400 reason = 'Bad Request' ).
      lo_response->set_header_field( name = 'Content-Type' value = 'application/json' ).
      lo_response->set_cdata( '{"error":"Parameter report is required"}' ).
      RETURN.
    ENDIF.

    " Check report exists
    SELECT SINGLE name FROM trdir INTO @DATA(lv_name) WHERE name = @lv_report.
    IF sy-subrc <> 0.
      lo_response->set_status( code = 404 reason = 'Not Found' ).
      lo_response->set_header_field( name = 'Content-Type' value = 'application/json' ).
      lo_response->set_cdata( '{"error":"Report not found: ' && lv_report && '"}' ).
      RETURN.
    ENDIF.

    " Build selection table from remaining query parameters
    LOOP AT lt_fields INTO DATA(ls_field).
      DATA(lv_fname) = to_upper( ls_field-name ).
      IF lv_fname = 'REPORT'.
        CONTINUE.
      ENDIF.
      CLEAR ls_param.
      ls_param-selname = lv_fname.
      ls_param-kind    = 'P'.
      ls_param-sign    = 'I'.
      ls_param-option  = 'EQ'.
      ls_param-low     = ls_field-value.
      APPEND ls_param TO lt_seltab.
    ENDLOOP.

    " Run report
    get_report_lines(
      EXPORTING iv_report = lv_report
                it_seltab = lt_seltab
      IMPORTING et_lines  = lt_lines
                ev_rc     = lv_rc ).

    " Build JSON response
    TYPES: BEGIN OF ty_response,
             report TYPE syrepid,
             lines  TYPE string_table,
             rc     TYPE sysubrc,
           END OF ty_response.

    DATA(ls_response) = VALUE ty_response(
      report = lv_report
      lines  = lt_lines
      rc     = lv_rc ).

    lv_json = /ui2/cl_json=>serialize(
      data   = ls_response
      pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).

    lo_response->set_status( code = 200 reason = 'OK' ).
    lo_response->set_header_field( name = 'Content-Type' value = 'application/json; charset=utf-8' ).
    lo_response->set_cdata( lv_json ).
  ENDMETHOD.

  METHOD set_cors_headers.
    io_response->set_header_field( name = 'Access-Control-Allow-Origin'  value = '*' ).
    io_response->set_header_field( name = 'Access-Control-Allow-Methods' value = 'GET, OPTIONS' ).
    io_response->set_header_field( name = 'Access-Control-Allow-Headers' value = 'Authorization, Content-Type' ).
  ENDMETHOD.

  METHOD parse_query_string.
    DATA: lv_pair TYPE string,
          lv_name TYPE string,
          lv_value TYPE string.

    CLEAR et_params.
    IF iv_query IS INITIAL.
      RETURN.
    ENDIF.

    SPLIT iv_query AT '&' INTO TABLE DATA(lt_pairs).
    LOOP AT lt_pairs INTO lv_pair.
      SPLIT lv_pair AT '=' INTO lv_name lv_value.
      APPEND VALUE #( name = lv_name value = lv_value ) TO et_params.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_report_lines.
    DATA: lt_list    TYPE TABLE OF abaplist,
          lt_listout TYPE TABLE OF char255.

    SUBMIT (iv_report)
      WITH SELECTION-TABLE it_seltab
      EXPORTING LIST TO MEMORY
      AND RETURN.

    ev_rc = sy-subrc.

    CALL FUNCTION 'LIST_FROM_MEMORY'
      TABLES
        listobject = lt_list
      EXCEPTIONS
        not_found  = 1
        OTHERS     = 2.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    CALL FUNCTION 'LIST_TO_ASCI'
      TABLES
        listasci           = lt_listout
        listobject         = lt_list
      EXCEPTIONS
        empty_list         = 1
        list_index_invalid = 2
        OTHERS             = 3.

    IF sy-subrc = 0.
      LOOP AT lt_listout INTO DATA(lv_line).
        APPEND CONV string( lv_line ) TO et_lines.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
