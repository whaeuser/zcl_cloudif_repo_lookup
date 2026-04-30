# ZCL_CLOUDIF_REPO_LOOKUP

> **Archived.** This repository has moved to https://github.tools.sap/D029676/zcl_cloudif_repo_lookup

ABAP class for determining the **Clean Core Level** of an ABAP object using the SAP Cloudification Repository data.

## Clean Core Levels

| Level | Meaning | Source |
|-------|---------|--------|
| **A** | Released API | `objectReleaseInfo_*.json`, state = `released` |
| **B** | Classic API | `objectClassifications_SAP.json`, state = `classicAPI` |
| **C** | Not classified (exists in system) | Not in JSON, but TADIR/TFDIR check positive |
| **D** | No API | `objectClassifications_SAP.json`, state = `noAPI` |

## Usage

### Report (SE38)

```
ZCLOUD_REPO_LOOKUP
  p_obj  = 'FUNC'
  p_name = 'BAPI_SALESORDER_CREATEFROMDAT2'
  p_edit = 'S4PRIVATE'
```

### Programmatic

```abap
DATA(ls_result) = zcl_cloudif_repo_lookup=>lookup(
  iv_object  = 'FUNC'
  iv_name    = 'BAPI_SALESORDER_CREATEFROMDAT2'
  iv_edition = 'S4PRIVATE' ).

" ls_result-level = 'B' (Classic API)
" ls_result-release_found / ls_result-classification_found
" ls_result-release_info / ls_result-classification
```

## Data Sources

| Edition | Release File |
|---------|-------------|
| S4PUBLIC | `objectReleaseInfoLatest.json` |
| S4PRIVATE | `objectReleaseInfo_PCELatest.json` |
| BTP | `objectReleaseInfo_BTPLatest.json` |

Classification: `objectClassifications_SAP.json` (edition-independent).

## Requirements

- SAP_BASIS >= 7.40 SP02 (`/ui2/cl_json`)
- HTTP access to `raw.githubusercontent.com`
- Package: `$TMP`

## SAP System

- System: ERX (ldai1erx.devsys.net.sap), Client 001
- Objects: `ZCL_CLOUDIF_REPO_LOOKUP` (CLAS), `ZCLOUD_REPO_LOOKUP` (PROG)
