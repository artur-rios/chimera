# Use Case Specification Document — Chimera

## 1. Introduction

### 1.1 Purpose

This document specifies Chimera's user-visible use cases. Each use case describes
its actors, preconditions, postconditions, main flow, alternative flows, and
requirements. Utility use cases share the same local-processing boundary: request
data is validated, processed locally, returned, and discarded.

### 1.2 Actors

| Actor | Description |
| --- | --- |
| **Developer** | Uses the browser, desktop, or CLI interface interactively. |
| **Local automation** | Invokes CLI commands and consumes deterministic text or JSON output. |
| **GitHub Releases** | Supplies native release metadata, checksums, and accepted update artifacts; receives no utility data. |

### 1.3 Use Case Overview

```mermaid
graph LR
    DEV((Developer))
    AUTO((Local automation))
    GH((GitHub Releases))

    subgraph "Schedule & Date"
        SD[UC-01–UC-02]
    end
    subgraph "Structured Data"
        DA[UC-03–UC-08]
    end
    subgraph "Number & Text"
        TX[UC-09–UC-15]
    end
    subgraph "Encoders & Decoders"
        EN[UC-16–UC-29]
    end
    subgraph Generators
        GE[UC-30–UC-37]
    end
    subgraph "Ciphers & Alphabets"
        CA[UC-38–UC-41]
    end
    subgraph Preferences
        PR[UC-42–UC-43]
    end
    subgraph Updates
        UP[UC-44–UC-45]
    end

    DEV --> SD
    DEV --> DA
    DEV --> TX
    DEV --> EN
    DEV --> GE
    DEV --> CA
    DEV --> PR
    DEV --> UP
    AUTO --> SD
    AUTO --> DA
    AUTO --> TX
    AUTO --> EN
    AUTO --> GE
    AUTO --> CA
    AUTO --> UP
    GH --> UP
```

---

## 2. Use Case Specifications

### UC-01: Parse Cron Expression

| Field | Value |
| --- | --- |
| **ID** | UC-01 |
| **Actors** | Developer, Local automation |
| **Description** | Explain a cron expression and calculate occurrences in a selected time zone. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The explanation and requested occurrences are returned; input is discarded. |
| **Requirements** | FR-SD-01–FR-SD-04, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a five- or six-field expression, time zone, and occurrence count.
2. Chimera validates and explains the expression, then calculates occurrences.
3. Chimera returns the localized or machine-readable result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The expression, time zone, or count is invalid. | Return a typed validation failure with no occurrences. |
| AF-02 | Calculation exceeds available resources. | Return a resource failure and discard intermediate data. |

### UC-02: Convert Date

| Field | Value |
| --- | --- |
| **ID** | UC-02 |
| **Actors** | Developer, Local automation |
| **Description** | Convert a date among epochs, formats, and IANA time zones. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The converted date is returned; input is discarded. |
| **Requirements** | FR-SD-05, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a date, source representation, target representation, and time zones.
2. Chimera validates the value and performs the conversion with the selected calendar rules.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | A date, pattern, epoch, or time zone is invalid or ambiguous. | Return a typed validation failure. |
| AF-02 | The value is outside the supported date range. | Return a range failure without a partial result. |

### UC-03: Convert JSON Array to Table

| Field | Value |
| --- | --- |
| **ID** | UC-03 |
| **Actors** | Developer, Local automation |
| **Description** | Render JSON-object array rows and columns as a table. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | A table is returned and the source is discarded. |
| **Requirements** | FR-DA-01–FR-DA-02, FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a JSON array and display options.
2. Chimera validates the array, derives columns, and preserves nested values as JSON.
3. Chimera returns the table and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The input is invalid JSON or not an object array. | Return a location-aware validation failure. |
| AF-02 | Rendering exceeds available resources. | Return a resource failure without a partial table. |

### UC-04: Convert JSON Array to CSV

| Field | Value |
| --- | --- |
| **ID** | UC-04 |
| **Actors** | Developer, Local automation |
| **Description** | Serialize JSON-object array rows as CSV. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | CSV text or a local file result is returned; source input is discarded. |
| **Requirements** | FR-DA-02–FR-DA-03, FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a JSON array and CSV delimiter/header options.
2. Chimera validates and serializes the rows with standards-compliant quoting.
3. Chimera returns or saves the CSV and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | JSON or CSV options are invalid. | Return a location-aware validation failure. |
| AF-02 | The selected output file cannot be written. | Return a file-access failure and keep no output copy. |

### UC-05: Convert JSON to YAML

| Field | Value |
| --- | --- |
| **ID** | UC-05 |
| **Actors** | Developer, Local automation |
| **Description** | Serialize a JSON-compatible value as YAML. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | YAML is returned and source input is discarded. |
| **Requirements** | FR-DA-04, FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies JSON and formatting options.
2. Chimera validates the input and serializes it as YAML.
3. Chimera returns the YAML and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The JSON is invalid. | Return a location-aware validation failure. |
| AF-02 | Serialization exceeds available resources. | Return a resource failure without partial YAML. |

### UC-06: Format JSON

| Field | Value |
| --- | --- |
| **ID** | UC-06 |
| **Actors** | Developer, Local automation |
| **Description** | Validate and indent JSON. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Formatted JSON is returned and input is discarded. |
| **Requirements** | FR-DA-05, FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies JSON and indentation options.
2. Chimera validates and formats the value.
3. Chimera returns the formatted JSON and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | JSON or indentation options are invalid. | Return a location-aware validation failure. |
| AF-02 | Clipboard or output-file access fails. | Return an access failure and retain no result. |

### UC-07: Format SQL

| Field | Value |
| --- | --- |
| **ID** | UC-07 |
| **Actors** | Developer, Local automation |
| **Description** | Format SQL for a selected supported dialect. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Formatted SQL is returned and input is discarded. |
| **Requirements** | FR-DA-06, FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies SQL, a dialect, and formatting options.
2. Chimera validates the selected dialect and formats the statement locally.
3. Chimera returns the formatted SQL and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The dialect or SQL structure is unsupported. | Return a location-aware validation failure. |
| AF-02 | Formatting exceeds available resources. | Return a resource failure without partial output. |

### UC-08: Format XML

| Field | Value |
| --- | --- |
| **ID** | UC-08 |
| **Actors** | Developer, Local automation |
| **Description** | Validate and indent XML. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Formatted XML is returned and input is discarded. |
| **Requirements** | FR-DA-07–FR-DA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies XML and indentation options.
2. Chimera validates and formats the document.
3. Chimera returns the XML and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | XML or indentation options are invalid. | Return a location-aware validation failure. |
| AF-02 | Clipboard or output-file access fails. | Return an access failure and retain no result. |

### UC-09: Convert Number Base

| Field | Value |
| --- | --- |
| **ID** | UC-09 |
| **Actors** | Developer, Local automation |
| **Description** | Convert an arbitrary-precision integer between bases. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The converted representation is returned and input is discarded. |
| **Requirements** | FR-TX-01, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a value, source base, and target base.
2. Chimera validates and converts the integer.
3. Chimera returns the converted representation and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | A base is outside 2–36 or a digit is invalid for its base. | Return a typed validation failure. |
| AF-02 | Conversion exceeds available resources. | Return a resource failure without partial output. |

### UC-10: Escape Text

| Field | Value |
| --- | --- |
| **ID** | UC-10 |
| **Actors** | Developer, Local automation |
| **Description** | Escape text using a supported mode. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Escaped text is returned and source input is discarded. |
| **Requirements** | FR-TX-02, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and an escape mode.
2. Chimera validates the mode and escapes the text.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The mode or options are invalid. | Return a typed validation failure. |
| AF-02 | Clipboard or output-file access fails. | Return an access failure and retain no result. |

### UC-11: Unescape Text

| Field | Value |
| --- | --- |
| **ID** | UC-11 |
| **Actors** | Developer, Local automation |
| **Description** | Unescape text using a supported mode. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Unescaped text is returned and source input is discarded. |
| **Requirements** | FR-TX-03, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and an unescape mode.
2. Chimera validates and decodes escape sequences.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The input contains malformed escape sequences. | Return a typed validation failure. |
| AF-02 | Clipboard or output-file access fails. | Return an access failure and retain no result. |

### UC-12: Compare Lists

| Field | Value |
| --- | --- |
| **ID** | UC-12 |
| **Actors** | Developer, Local automation |
| **Description** | Compare two line-based lists with normalization options. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Left-only, right-only, intersection, and equality results are returned. |
| **Requirements** | FR-TX-04–FR-TX-05, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies two lists and comparison options.
2. Chimera normalizes and compares the lists.
3. Chimera returns all comparison sets and discards the inputs.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Comparison options are contradictory or invalid. | Return a typed validation failure. |
| AF-02 | Comparison exceeds available resources. | Return a resource failure without partial sets. |

### UC-13: Analyze Text

| Field | Value |
| --- | --- |
| **ID** | UC-13 |
| **Actors** | Developer, Local automation |
| **Description** | Calculate text character, word, line, and byte counts. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Counts are returned and input is discarded. |
| **Requirements** | FR-TX-06, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text.
2. Chimera applies the documented Unicode and line-boundary rules.
3. Chimera returns all counts and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | File or clipboard input cannot be read. | Return an access failure. |
| AF-02 | Analysis exceeds available resources. | Return a resource failure without partial counts. |

### UC-14: Transform Text

| Field | Value |
| --- | --- |
| **ID** | UC-14 |
| **Actors** | Developer, Local automation |
| **Description** | Apply case, whitespace, sorting, or deduplication transformations. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Transformed text is returned and input is discarded. |
| **Requirements** | FR-TX-07, FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and one ordered transformation selection.
2. Chimera validates and applies the transformation.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The transformation or options are invalid. | Return a typed validation failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-15: Compare Text

| Field | Value |
| --- | --- |
| **ID** | UC-15 |
| **Actors** | Developer, Local automation |
| **Description** | Compare two texts at line, word, or character granularity. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | A structured difference result is returned; both inputs are discarded. |
| **Requirements** | FR-TX-08–FR-TX-11, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies two texts and a comparison granularity.
2. Chimera validates and calculates additions, removals, and unchanged spans.
3. Chimera returns the difference result and discards both inputs.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The granularity or options are invalid. | Return a typed validation failure. |
| AF-02 | Comparison exceeds available resources. | Return a resource failure without a partial diff. |

### UC-16: Base64 Encode

| Field | Value |
| --- | --- |
| **ID** | UC-16 |
| **Actors** | Developer, Local automation |
| **Description** | Base64-encode text or local file bytes. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Base64 text is returned; input bytes are discarded. |
| **Requirements** | FR-EN-01, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text or a local file.
2. Chimera reads and encodes the bytes locally.
3. Chimera returns or saves the Base64 result and discards the source.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The source file cannot be read. | Return a file-access failure. |
| AF-02 | Encoding exceeds available resources. | Return a resource failure without partial output. |

### UC-17: Base64 Decode

| Field | Value |
| --- | --- |
| **ID** | UC-17 |
| **Actors** | Developer, Local automation |
| **Description** | Decode Base64 to text, bytes, or an image preview. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded output is returned or saved; inputs are discarded. |
| **Requirements** | FR-EN-02–FR-EN-03, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies Base64 and chooses text or binary output.
2. Chimera validates, decodes, and previews supported images when applicable.
3. Chimera returns or saves the bytes and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Base64 or text decoding is malformed. | Return a typed validation failure. |
| AF-02 | The output file cannot be written. | Return a file-access failure and retain no copy. |

### UC-18: Inspect Certificate

| Field | Value |
| --- | --- |
| **ID** | UC-18 |
| **Actors** | Developer, Local automation |
| **Description** | Parse local certificate input and report metadata. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Parsed metadata is returned; certificate input is discarded. |
| **Requirements** | FR-EN-04, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies PEM, DER, or Base64 certificate data.
2. Chimera parses supported fields locally.
3. Chimera returns metadata and discards the certificate bytes.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The representation is malformed or unsupported. | Return a certificate validation failure. |
| AF-02 | File input cannot be read. | Return a file-access failure. |

### UC-19: Convert Certificate

| Field | Value |
| --- | --- |
| **ID** | UC-19 |
| **Actors** | Developer, Local automation |
| **Description** | Convert certificate representation without altering its content. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The converted representation is returned or saved; source bytes are discarded. |
| **Requirements** | FR-EN-05, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a supported certificate and target representation.
2. Chimera validates and converts the representation locally.
3. Chimera returns or saves the output and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The source or target representation is invalid. | Return a certificate validation failure. |
| AF-02 | The output file cannot be written. | Return a file-access failure and retain no copy. |

### UC-20: GZIP Compress

| Field | Value |
| --- | --- |
| **ID** | UC-20 |
| **Actors** | Developer, Local automation |
| **Description** | Compress text or local file bytes using GZIP. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Compressed bytes are returned or saved; source bytes are discarded. |
| **Requirements** | FR-EN-06, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text or a local file and compression options.
2. Chimera validates and compresses the bytes locally.
3. Chimera returns or saves the archive and discards the source.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Input or compression options are invalid. | Return a typed validation failure. |
| AF-02 | File access or resources are insufficient. | Return the applicable failure without partial output. |

### UC-21: GZIP Decompress

| Field | Value |
| --- | --- |
| **ID** | UC-21 |
| **Actors** | Developer, Local automation |
| **Description** | Decompress valid GZIP bytes. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decompressed bytes are returned or saved; source bytes are discarded. |
| **Requirements** | FR-EN-07, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies local GZIP data and an output mode.
2. Chimera validates and decompresses the data locally.
3. Chimera returns or saves the output and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The archive is malformed, corrupt, or unsupported. | Return a typed decoding failure. |
| AF-02 | File access or resources are insufficient. | Return the applicable failure without partial output. |

### UC-22: HTML Encode

| Field | Value |
| --- | --- |
| **ID** | UC-22 |
| **Actors** | Developer, Local automation |
| **Description** | Encode text using HTML entities. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Encoded text is returned and input is discarded. |
| **Requirements** | FR-EN-08, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and entity options.
2. Chimera validates and encodes the text.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Entity options are invalid. | Return a typed validation failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-23: HTML Decode

| Field | Value |
| --- | --- |
| **ID** | UC-23 |
| **Actors** | Developer, Local automation |
| **Description** | Decode HTML entities to text. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded text is returned and input is discarded. |
| **Requirements** | FR-EN-09, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies entity-encoded text.
2. Chimera validates and decodes recognized entities.
3. Chimera returns the text and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The input contains malformed entities. | Return a typed decoding failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-24: Create and Sign JWT

| Field | Value |
| --- | --- |
| **ID** | UC-24 |
| **Actors** | Developer, Local automation |
| **Description** | Create and locally sign a JWT. |
| **Preconditions** | Chimera is available locally; the actor possesses any required key. |
| **Postconditions** | A signed token is returned; claims and keys are discarded. |
| **Requirements** | FR-EN-10, FR-EN-12, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies header, claims, algorithm, and a compatible local key.
2. Chimera validates and signs the token locally.
3. Chimera returns the JWT and removes claims and key material from memory.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Claims, algorithm, or key are invalid or incompatible. | Return a typed signing failure. |
| AF-02 | File access or cryptographic processing fails. | Return the applicable failure without logging sensitive data. |

### UC-25: Inspect and Verify JWT

| Field | Value |
| --- | --- |
| **ID** | UC-25 |
| **Actors** | Developer, Local automation |
| **Description** | Decode a JWT and optionally verify its signature locally. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Header, claims, and verification outcome are returned; sensitive input is discarded. |
| **Requirements** | FR-EN-11–FR-EN-12, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a JWT and, when verification is requested, a local key.
2. Chimera decodes the token and verifies the signature locally.
3. Chimera returns parsed data and status, then removes token and key data from memory.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Token structure or key material is invalid. | Return a typed decoding or verification failure. |
| AF-02 | The signature does not verify. | Return parsed non-trusted data with an explicit failed status. |

### UC-26: Encode QR Code

| Field | Value |
| --- | --- |
| **ID** | UC-26 |
| **Actors** | Developer, Local automation |
| **Description** | Generate a QR image from text. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | A QR image is returned or saved; input is discarded. |
| **Requirements** | FR-EN-13, FR-EN-17–FR-EN-18, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text, error-correction, size, and image options.
2. Chimera validates and renders the QR image locally.
3. Chimera returns or saves the image and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Content or QR options exceed the supported capacity. | Return a typed validation failure. |
| AF-02 | The output file cannot be written. | Return a file-access failure and retain no copy. |

### UC-27: Decode QR Code

| Field | Value |
| --- | --- |
| **ID** | UC-27 |
| **Actors** | Developer, Local automation |
| **Description** | Decode a QR code from a local image. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded text is returned; image bytes are discarded. |
| **Requirements** | FR-EN-14, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies a supported local image.
2. Chimera detects and decodes a QR symbol locally.
3. Chimera returns its content and discards the image bytes.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The image is unsupported, corrupt, or contains no decodable QR code. | Return a typed decoding failure. |
| AF-02 | The image file cannot be read. | Return a file-access failure. |

### UC-28: URL Encode

| Field | Value |
| --- | --- |
| **ID** | UC-28 |
| **Actors** | Developer, Local automation |
| **Description** | Percent-encode a full value or URL component. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Encoded text is returned and input is discarded. |
| **Requirements** | FR-EN-15, FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and selects full-value or component mode.
2. Chimera validates and encodes the value.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The mode or character options are invalid. | Return a typed validation failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-29: URL Decode

| Field | Value |
| --- | --- |
| **ID** | UC-29 |
| **Actors** | Developer, Local automation |
| **Description** | Decode percent-encoded text. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded text is returned and input is discarded. |
| **Requirements** | FR-EN-16–FR-EN-17, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies percent-encoded text.
2. Chimera validates and decodes the value.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Percent or text encoding is malformed. | Return a typed decoding failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-30: Generate Hash

| Field | Value |
| --- | --- |
| **ID** | UC-30 |
| **Actors** | Developer, Local automation |
| **Description** | Calculate a selected cryptographic or legacy hash. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The digest and any legacy warning are returned; input is discarded. |
| **Requirements** | FR-GE-01–FR-GE-02, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text or a local file and selects an algorithm.
2. Chimera calculates the digest locally and adds the required legacy warning.
3. Chimera returns the digest and discards the input.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The algorithm or input source is invalid. | Return a typed validation failure. |
| AF-02 | File access or resources are insufficient. | Return the applicable failure without partial output. |

### UC-31: Generate Checksum

| Field | Value |
| --- | --- |
| **ID** | UC-31 |
| **Actors** | Developer, Local automation |
| **Description** | Calculate a CRC32 or Adler-32 checksum. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | The checksum is returned; input is discarded. |
| **Requirements** | FR-GE-03, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text or a local file and selects a checksum algorithm.
2. Chimera calculates the checksum locally.
3. Chimera returns the value and discards the input.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The algorithm or input source is invalid. | Return a typed validation failure. |
| AF-02 | File access or resources are insufficient. | Return the applicable failure without partial output. |

### UC-32: Generate Lorem Ipsum

| Field | Value |
| --- | --- |
| **ID** | UC-32 |
| **Actors** | Developer, Local automation |
| **Description** | Generate requested Lorem Ipsum units. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Generated text is returned. |
| **Requirements** | FR-GE-04, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor selects words, sentences, or paragraphs and supplies a count.
2. Chimera validates and generates the requested text locally.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Unit or count is invalid. | Return a typed validation failure. |
| AF-02 | Generation exceeds available resources. | Return a resource failure without partial text. |

### UC-33: Generate Password

| Field | Value |
| --- | --- |
| **ID** | UC-33 |
| **Actors** | Developer, Local automation |
| **Description** | Generate a password satisfying selected constraints. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | A password is returned and not retained. |
| **Requirements** | FR-GE-05, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies length and character-class constraints.
2. Chimera validates the constraints and generates a password locally.
3. Chimera returns the password and removes it from application state after use.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Constraints are impossible or invalid. | Return a typed validation failure. |
| AF-02 | Secure random generation fails. | Return a processing failure without a fallback value. |

### UC-34: Generate UUID or GUID

| Field | Value |
| --- | --- |
| **ID** | UC-34 |
| **Actors** | Developer, Local automation |
| **Description** | Generate version 4 or version 7 UUID/GUID values. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Requested identifiers are returned. |
| **Requirements** | FR-GE-06–FR-GE-07, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor selects identifier version, text representation, and count.
2. Chimera validates and generates the identifiers locally.
3. Chimera returns the values and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Version, representation, or count is invalid. | Return a typed validation failure. |
| AF-02 | Random or time-based generation fails. | Return a processing failure without partial success. |

### UC-35: Generate Credit Card

| Field | Value |
| --- | --- |
| **ID** | UC-35 |
| **Actors** | Developer, Local automation |
| **Description** | Generate a checksum-valid synthetic card number from a test range. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Clearly labeled synthetic card data is returned. |
| **Requirements** | FR-GE-08, FR-GE-10, FR-GE-13, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor selects a supported card network and count.
2. Chimera generates test-range values and verifies their checksums.
3. Chimera returns clearly labeled synthetic data and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Network or count is invalid. | Return a typed validation failure. |
| AF-02 | A generated value fails internal validation. | Discard it and return a generation failure if a valid replacement cannot be produced. |

### UC-36: Generate Identity Document

| Field | Value |
| --- | --- |
| **ID** | UC-36 |
| **Actors** | Developer, Local automation |
| **Description** | Generate an approved synthetic US or Brazilian identifier. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | A structurally valid, clearly labeled synthetic identifier is returned. |
| **Requirements** | FR-GE-09–FR-GE-10, FR-GE-13, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor selects locale, identifier type, and count.
2. Chimera generates and validates values against the applicable rules.
3. Chimera returns clearly labeled synthetic identifiers and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Locale, identifier type, or count is invalid. | Return a typed validation failure. |
| AF-02 | A generated value fails internal validation. | Discard it and return a generation failure if replacement fails. |

### UC-37: Generate Person

| Field | Value |
| --- | --- |
| **ID** | UC-37 |
| **Actors** | Developer, Local automation |
| **Description** | Generate an internally consistent synthetic US or Brazilian person. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Clearly labeled locale-consistent person data is returned. |
| **Requirements** | FR-GE-09–FR-GE-13, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor selects a locale, optional field constraints, and count.
2. Chimera generates fields and identifiers, then validates cross-field consistency.
3. Chimera returns clearly labeled synthetic people and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Locale, field constraints, or count is invalid. | Return a typed validation failure. |
| AF-02 | Consistent data cannot be generated. | Return a generation failure without a partial person. |

### UC-38: Encode with Cipher

| Field | Value |
| --- | --- |
| **ID** | UC-38 |
| **Actors** | Developer, Local automation |
| **Description** | Encode text using a supported classical cipher. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Encoded text is returned and input/key data is discarded. |
| **Requirements** | FR-CA-01, FR-CA-03–FR-CA-04, FR-CA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text, a cipher, required parameters, and character policy.
2. Chimera validates and encodes the text locally.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Cipher, key, parameter, or character policy is invalid. | Return a typed validation failure. |
| AF-02 | Input contains a prohibited unsupported symbol. | Return a symbol failure at its location. |

### UC-39: Decode with Cipher

| Field | Value |
| --- | --- |
| **ID** | UC-39 |
| **Actors** | Developer, Local automation |
| **Description** | Decode text using a supported classical cipher. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded text is returned and input/key data is discarded. |
| **Requirements** | FR-CA-02–FR-CA-04, FR-CA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text, a cipher, required parameters, and character policy.
2. Chimera validates and decodes the text locally.
3. Chimera returns the result and discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Cipher, key, parameter, or character policy is invalid. | Return a typed validation failure. |
| AF-02 | Input contains a prohibited unsupported symbol. | Return a symbol failure at its location. |

### UC-40: Encode with Alphabet

| Field | Value |
| --- | --- |
| **ID** | UC-40 |
| **Actors** | Developer, Local automation |
| **Description** | Encode text as Morse, NATO phonetic, or Braille. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Encoded text and mapping information are returned; input is discarded. |
| **Requirements** | FR-CA-05, FR-CA-07–FR-CA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies text and selects an alphabet.
2. Chimera validates and encodes using the published mapping.
3. Chimera returns the result and mapping reference, then discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The alphabet is invalid or input contains unsupported symbols. | Return a typed symbol failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-41: Decode Alphabet

| Field | Value |
| --- | --- |
| **ID** | UC-41 |
| **Actors** | Developer, Local automation |
| **Description** | Decode Morse, NATO phonetic, or Braille input. |
| **Preconditions** | Chimera is available locally. |
| **Postconditions** | Decoded text and mapping information are returned; input is discarded. |
| **Requirements** | FR-CA-06–FR-CA-08, FR-PL-01–FR-PL-06, FR-PL-09–FR-PL-11 |

**Main Flow**

1. The actor supplies encoded input and selects an alphabet.
2. Chimera validates and decodes using the published mapping.
3. Chimera returns the result and mapping reference, then discards the request.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Input contains an invalid or ambiguous symbol sequence. | Return a typed decoding failure. |
| AF-02 | Output access fails. | Return an access failure and retain no result. |

### UC-42: Change Theme

| Field | Value |
| --- | --- |
| **ID** | UC-42 |
| **Actors** | Developer |
| **Description** | Select and persist the system, light, or dark theme. |
| **Preconditions** | An interactive Chimera interface is running. |
| **Postconditions** | The selected theme is applied and stored locally. |
| **Requirements** | FR-PL-07 |

**Main Flow**

1. The developer selects the system, light, or dark theme; the system theme, the default, follows the device's appearance.
2. Chimera applies the theme and stores the value locally.
3. A later launch restores the stored value.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Local preference storage is unavailable. | Apply the theme for the current session and report that it was not saved. |
| AF-02 | A stored value is invalid. | Use the system default without failing application startup. |

### UC-43: Change Language

| Field | Value |
| --- | --- |
| **ID** | UC-43 |
| **Actors** | Developer |
| **Description** | Select and persist English or Brazilian Portuguese. |
| **Preconditions** | An interactive Chimera interface is running. |
| **Postconditions** | The selected language is applied and stored locally. |
| **Requirements** | FR-PL-08 |

**Main Flow**

1. The developer selects English or Brazilian Portuguese.
2. Chimera applies the catalog and stores the language locally.
3. A later launch restores the stored language.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Local preference storage is unavailable. | Apply the language for the current session and report that it was not saved. |
| AF-02 | A stored value or translation key is invalid. | Use the English default and report the localization failure diagnostically. |

### UC-44: Check for Update

| Field | Value |
| --- | --- |
| **ID** | UC-44 |
| **Actors** | Developer, Local automation, GitHub Releases |
| **Description** | Check whether a compatible native update is available. |
| **Preconditions** | An installed desktop or CLI application has network access. |
| **Postconditions** | Update availability is reported; no artifact is downloaded. |
| **Requirements** | FR-UP-02–FR-UP-04, FR-UP-08 |

**Main Flow**

1. The actor starts a check or Chimera performs its configured installed-app check.
2. Chimera reads release metadata and compares compatible versions.
3. Chimera reports current status or describes the update and requests approval.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | GitHub is unavailable or metadata is invalid. | Report an update-check failure and continue running the installed version. |
| AF-02 | No compatible newer release exists. | Report that the installation is current without prompting. |

### UC-45: Apply Update

| Field | Value |
| --- | --- |
| **ID** | UC-45 |
| **Actors** | Developer, Local automation, GitHub Releases |
| **Description** | Download, verify, and apply an explicitly accepted native update. |
| **Preconditions** | UC-44 found a compatible update and the user approved it. |
| **Postconditions** | The verified update is installed, or the prior working version remains available. |
| **Requirements** | FR-UP-05–FR-UP-08 |

**Main Flow**

1. Chimera downloads the approved platform artifact and published checksum.
2. Chimera verifies integrity and invokes the platform update workflow.
3. Chimera confirms completion and removes temporary update data.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Download or checksum verification fails. | Reject the artifact, remove temporary data, and preserve the installed version. |
| AF-02 | Installation fails or needs elevation. | Report actionable status and preserve or restore the working version. |

---

## 2.8 Developer Workflow Automation

### UC-47: Create Project from Template

**Actors:** Developer, local automation. **Targets:** native Windows/Linux GUI and CLI; web returns unsupported.

**Requirements:** FR-DW-01 and shared FR-PL requirements.

**Preconditions:** The actor selects a new destination under an existing writable parent.
**Postconditions:** All pinned template files exist, or a typed failure is returned with no existing content overwritten.

## Source traceability

- [`cli-utils init-proj`](https://github.com/artur-rios/cli-utils/blob/3f0c9a9a95ba9ef9d424377b10c94ca340feb0ff/commands/init-proj.ps1)
- [`cli-utils` documentation](https://github.com/artur-rios/cli-utils/blob/3f0c9a9a95ba9ef9d424377b10c94ca340feb0ff/README.md#init-proj)

## Main flow

1. The actor supplies a new destination name or path.
2. Chimera validates that the parent is writable and the destination does not already exist.
3. Chimera materializes a versioned `project-template` snapshot, including hidden files and excluding `.git`.
4. Chimera reports the created path and template version.

## Alternative flows

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The destination is missing, invalid, already exists, or is not writable. | Return a typed validation or access failure without changing the destination. |
| AF-02 | The packaged template is missing, corrupt, or cannot be copied completely. | Remove partial output when safe and report a typed scaffold failure. |

## Acceptance criteria

- [ ] The basic operation works offline using a versioned template bundled with Chimera.
- [ ] The resulting tree matches the approved template fixture, including dotfiles and excluding `.git`.
- [ ] CLI and supported native GUI surfaces use one shared scaffold service.
- [ ] Failures do not overwrite an existing destination or report partial output as success.

### UC-48: Type Periodic Commands

**Actor:** Local desktop or CLI user. **Requirement:** FR-DW-02.

**Purpose:** Run a visible sequence of fixed `echo Hello World <n>` commands
inside a dedicated Windows console owned by this operation, until stopped.

**Source traceability:** [issue #97](https://github.com/artur-rios/chimera/issues/97)
and [`cli-utils/commands/ktype.ps1` at 3f0c9a9a95ba9ef9d424377b10c94ca340feb0ff](https://github.com/artur-rios/cli-utils/blob/3f0c9a9a95ba9ef9d424377b10c94ca340feb0ff/commands/ktype.ps1).

**Main flow:**

1. The actor opens `/terminal/type-periodic` or invokes
   `chimera terminal type-periodic [--interval=<seconds>]`.
2. The shared service normalizes the interval to a positive signed 32-bit
   decimal integer and launches its own `cmd.exe /d` in a new console.
3. After 1 second it activates that console and reports the effective interval
   in the selected interface language. It waits 15 seconds, then the interval.
4. Immediately before each input write the native adapter verifies that the
   original child is alive, belongs to the attached console, and that the
   captured console window is foreground. It writes `echo Hello World 1` plus
   Enter through that console's scoped input handle. Each subsequent interval
   increments the suffix by one.
5. The actor selects Stop or uses Ctrl+C (also SIGTERM on Linux hosts). The
   shared cancellation token interrupts pending timers; the service awaits
   cleanup of the owned console and helper and reports the number sent.
   Navigating away or detaching the desktop app also cancels its operation.

| Alternative | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Interval is absent, empty, nondecimal, nonnumeric, nonpositive, or outside signed 32-bit range. | Use and report the 20-second default. |
| AF-02 | Target is Linux or web. | Return typed `type_periodic_unsupported`; launch nothing. |
| AF-03 | Launch, activation, console attachment, owned-input access, helper protocol, or input write fails. | Return typed `type_periodic_automation`; stop and await cleanup. Windows terminal hosts that cannot expose an owned foreground console fail closed. |
| AF-04 | Captured console loses foreground or the original process/console cannot be verified at send time. | Stop with `type_periodic_focus_lost` or automation failure; never redirect input into another window. No automatic resume. |
| AF-05 | Stop occurs before launch or during any delay. | Return a successful stopped result without further input; a pre-cancelled operation launches nothing. |
| AF-06 | A service instance already has a running operation. | Return `type_periodic_busy` without sharing or replacing its child. |
| AF-07 | Cleanup cannot be confirmed. | Return `type_periodic_cleanup`; no further commands are scheduled. |

**Security boundary:** No global keyboard injection, clipboard paste, user-supplied
command text, or network access. The native helper creates the child suspended,
assigns it to a kill-on-close job, then resumes it. It attaches only to that
child's console and writes through a captured `CONIN$` handle. Focus changes
cannot redirect that handle. Only fixed failure codes cross the adapter;
raw process output, paths, and exceptions are discarded.

**Postconditions:** No pending service timer, active automation loop, or owned
helper remains after the result completes. A stopped operation closes its own
terminal and never closes unrelated terminals. English and Brazilian Portuguese
messages cover start, effective interval, stop, and every failure.

---

### UC-50: Clean .NET Build Artifacts

| Field | Value |
| --- | --- |
| **ID** | UC-50 |
| **Actors** | Developer, Local automation |
| **Description** | Preview and remove native .NET build artifact directories inside one selected source root. |
| **Preconditions** | A native Windows/Linux interface and a readable local source directory. |
| **Postconditions** | Only approved artifact trees are removed; every retained artifact is reported. |
| **Requirements** | FR-DW-04, BR-DW-04, FR-PL-03–FR-PL-06 |

**Source traceability:** [PowerShell clean.ps1](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/clean.ps1), [Python clean.py](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/clean.py), [issue #99](https://github.com/artur-rios/chimera/issues/99).

**Main Flow**

1. The actor selects a source root, defaulting to `./src` when available.
2. Chimera validates the root and previews its resolved path and topmost `bin`/`obj` directories, without following links or modifying files.
3. The actor explicitly confirms the displayed scope in the desktop dialog or CLI prompt; automation uses `--yes`.
4. The shared service revalidates scope, removes approved directories, and reports the actual removed count and every retained path.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Root missing, not a directory, contains traversal, resolves through a link/junction/case alias, or changes after preview. | Typed validation failure; delete nothing for an invalid root. Unsafe artifact paths are individually retained. |
| AF-02 | No artifact directories exist. | Successful zero-count no-op without prompting. |
| AF-03 | A path is locked, denied, changed, or unsafe at deletion. | Continue within validated scope; return a partial-failure report naming every retained artifact. |
| AF-04 | Actor declines, closes the dialog, or provides no explicit affirmative answer. | Delete nothing; CLI exits nonzero. |
| AF-05 | Web or another unsupported target is used. | Explain native Windows/Linux support and expose no filesystem action. |

### UC-52: Bump .NET Project Version

| Field | Value |
| --- | --- |
| **ID** | UC-52 |
| **Actors** | Developer, Local automation |
| **Description** | Set or increment a project's numeric version while preserving a recoverable original through verification. |
| **Preconditions** | Native Windows/Linux interface and one readable/writable `.csproj`. |
| **Postconditions** | Updated bytes and version are verified, or the original is restored/recoverable from the reported backup. |
| **Requirements** | FR-DW-06, BR-DW-06, FR-PL-03–FR-PL-06 |

**Source traceability:** [PowerShell bump.ps1](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/bump.ps1), [Python bump.py](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/bump.py), [issue #101](https://github.com/artur-rios/chimera/issues/101).

**Main Flow**

1. The actor supplies an explicit numeric `MAJOR.MINOR.PATCH` version or one major/minor/patch increment, and optionally a project file or directory.
2. Chimera discovers exactly one immediate `.csproj` (default `./src`), validates its XML/encoding, reads `<Version>` and computes the target.
3. Chimera creates and verifies an exclusive sibling backup, stages updated bytes and checks the source has not changed.
4. Chimera replaces only the targeted version source span (or inserts a valid element), rereads and verifies the exact bytes and version, then removes the backup and reports old/new versions and project path.

**Alternative Flows**

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Zero or multiple projects are discovered. | Typed discovery failure listing candidates; no backup or modification. |
| AF-02 | Invalid/mixed version modes, invalid target, or increment without an existing valid version. | Typed version failure; no backup or modification. |
| AF-03 | XML parsing, backup, staging, replacement or verification fails. | Never report success. Restore the original when safe; retain and report the backup path even after rollback. If restoration fails, explicitly report manual recovery is required. Source conflicts preserve the newer source and backup. |
| AF-04 | Multiple/complex Version elements, DTD, unsupported encoding or linked project path. | Typed validation/access failure before mutation. |
| AF-05 | Verification succeeds but backup cleanup is denied. | Report the verified bump and the retained original backup path. |
| AF-06 | Web or another unsupported target is used. | Native-only message and no filesystem action. |


### UC-53: Create .NET Release Tag

**Actors:** Developer, local automation. **Targets:** Windows/Linux desktop and CLI; web unsupported.
**Requirements:** FR-DW-07, shared FR-PL requirements.
**Preconditions:** One project with a valid semantic Version exists inside a Git working tree.
**Postconditions:** An annotated local tag exists; only an explicit push may publish it. Failed pushes retain and report the local tag.

## Source traceability

- [`dotnet-tools tag`](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/tag.ps1)
- [`python-dotnet-tools tag`](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/tag.py)

## Main flow

1. The actor selects a project scope and whether to push, defaulting the remote to `origin`.
2. Chimera resolves exactly one `.csproj`, reads its version, verifies the Git repository, and confirms that `v<version>` does not exist.
3. Chimera creates annotated tag `v<version>` with message `Release <version>`.
4. When requested, Chimera pushes only that tag to the selected remote and reports local and remote outcomes separately.

## Alternative flows

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | Project discovery is ambiguous, the project has no valid version, or the target is not a Git repository. | Return a typed validation or discovery failure without creating a tag. |
| AF-02 | The tag already exists. | Return a conflict result and leave the existing tag unchanged. |
| AF-03 | Local tag creation succeeds but push fails. | Report the retained local tag and failed remote operation without claiming complete success. |

## Acceptance criteria

- [ ] Tag naming, annotation, optional push, and remote selection match the source tools.
- [ ] No force operation, tag overwrite, credential logging, or implicit push is allowed.
- [ ] Native desktop and CLI adapters share project discovery, Git execution, cancellation, and diagnostics; web is explicitly unsupported.



### UC-54: Scaffold NuGet Library Repository

**Actors:** Developer and local automation. **Targets:** Windows/Linux native
GUI and CLI; web returns a typed unsupported result. **Requirement:** FR-DW-08.
**Prerequisite:** UC-47's shared transactional scaffold writer.

**Traceability:** [issue #103](https://github.com/artur-rios/chimera/issues/103),
[`dotnet-tools init-lib.ps1` at 7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/init-lib.ps1)
and [`python-dotnet-tools init_lib.py` at c7255b386ca49a40cbafde7c6e4edd29b25fdebf](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/init_lib.py).

**Main flow:**

1. The actor opens `/dotnet/init-lib` or invokes `chimera dotnet init-lib`.
   Supply every individual field/flag, or choose one UTF-8 JSON file using
   `--parameters=<path>`; `--json` selects machine-readable result output.
2. The shared parser validates required source keys `RootFolder`,
   `SolutionName`, `ProjectName`, `Author`, `Company`, `Description`, `Version`,
   `PackageId`, and `RepositoryUrl`. No implicit parameter file is loaded.
   Names are portable dotted .NET identifiers (project namespaces exclude C#
   reserved keywords); package IDs contain 1–100 ASCII letters, digits, dots,
   underscores, or hyphens; strict SemVer numeric core components are at most
   65534 for buildable assembly versions; repository URLs are absolute HTTPS
   without credentials/fragments. Metadata is nonempty single-line XML text,
   at most 4096 characters, with no MSBuild expressions or encoded expansions.
   The explicit JSON document is at most 64 KiB and contains string values.
3. The offline renderer uses versioned, embedded templates to produce
   `.editorconfig`, `.gitignore`, `.wakatime-project`, original license and
   attribution, README/versioning instructions, `src/<Solution>.sln`, the
   NuGet library project and sample source, the referenced xUnit test project
   and sample test, and `docs/.gitkeep`. The library targets .NET 10 and retains
   supplied NuGet metadata. XML text is escaped without recursive substitution.
4. UC-47's shared writer exclusively reserves a nonexistent destination under
   an existing writable parent, creates and verifies every file, and returns
   the absolute destination, template version, and every created file path.
   Generation does not invoke dotnet, Git, restore, build, publish, or network
   services. All request/output data is ephemeral.

| Alternative | Condition | Outcome |
| --- | --- | --- |
| AF-01 | JSON and any individual value are mixed, including an explicit empty flag. | Reject input mode before reading the JSON file or writing anything. |
| AF-02 | Required values, JSON shape, names, SemVer, destination name, or metadata are invalid. | Return `dotnet-scaffold-validation` with stable field identifiers and localized field feedback; create nothing. |
| AF-03 | Parameter file is inaccessible or too large at the native read boundary. | Return a localized typed input-access error; do not invoke the scaffold service. |
| AF-04 | Destination exists (file/directory/link), parent is absent, or access is denied. | Return the shared typed access/conflict result and preserve all existing content. |
| AF-05 | Rendering, bundle validation, byte writing, or verification fails. | Return a typed rendering/scaffold error; remove only still-owned partial output when safe. Preserve externally introduced content and report retained paths if rollback cannot safely complete. |
| AF-06 | Actor uses the web target. | Return `scaffold-unsupported`; no native writes, archive export, or network requests occur. |

**Acceptance evidence:** Independent complete golden fixtures verify template
output and equivalent field/JSON modes. Native tests verify every reported
path, existing destinations, and rollback after partial writes. The acceptance
tool restores, builds, tests, and packs a generated solution using a real .NET
10 SDK; CI runs it on Windows and Linux. Source normalizations and build fixes
are documented in [template provenance](../reference/dotnet-library-templates.md).

### UC-56: Scaffold .NET Project

**Actors:** Developer, local automation. **Targets:** native Windows/Linux desktop and CLI. Web returns unsupported.
**Requirements:** FR-DW-10, shared FR-PL requirements.
**Preconditions:** A valid project name and an existing writable parent are supplied.
**Postconditions:** One approved project is written in a new destination, or existing content is preserved and safe partial output removed.

## Source traceability

- [`dotnet-tools init-proj`](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/init-proj.ps1)
- [`python-dotnet-tools init-proj`](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/init_proj.py)

## Main flow

1. The actor supplies a project name and selects minimal or NuGet mode; minimal is the default.
2. Chimera validates the name, mutually exclusive modes, and a target directory that does not exist.
3. Chimera creates `<ProjectName>/<ProjectName>.csproj` from the selected versioned template.
4. Chimera validates the generated project and reports its path and selected mode.

## Alternative flows

| ID | Condition | Outcome |
| --- | --- | --- |
| AF-01 | The name is missing or invalid, both modes are selected, or an unknown option is supplied. | Return a typed validation failure and create nothing. |
| AF-02 | The destination already exists or is not writable. | Return a typed access/conflict failure without overwriting content. |
| AF-03 | Template rendering or validation fails after creation begins. | Remove partial output when safe and report a typed scaffold failure. |

## Acceptance criteria

- [ ] Minimal mode emits the approved minimal `.csproj`; NuGet mode retains all approved metadata elements with blank values.
- [ ] Templates are versioned, available offline, and validated by golden fixtures plus a real `dotnet` project evaluation on Windows and Linux.
- [ ] Native desktop and CLI adapters use one shared validation, rendering, and transactional-write service; web may export an archive if equivalent output is preserved.


## 3. Use Case — Requirements Traceability

| Use Case | Requirements |
| --- | --- |
| UC-01 Parse Cron Expression | FR-SD-01–FR-SD-04, shared FR-PL requirements |
| UC-02 Convert Date | FR-SD-05, shared FR-PL requirements |
| UC-03 Convert JSON Array to Table | FR-DA-01–FR-DA-02, FR-DA-08, shared FR-PL requirements |
| UC-04 Convert JSON Array to CSV | FR-DA-02–FR-DA-03, FR-DA-08, shared FR-PL requirements |
| UC-05 Convert JSON to YAML | FR-DA-04, FR-DA-08, shared FR-PL requirements |
| UC-06 Format JSON | FR-DA-05, FR-DA-08, shared FR-PL requirements |
| UC-07 Format SQL | FR-DA-06, FR-DA-08, shared FR-PL requirements |
| UC-08 Format XML | FR-DA-07–FR-DA-08, shared FR-PL requirements |
| UC-09 Convert Number Base | FR-TX-01, FR-TX-11, shared FR-PL requirements |
| UC-10 Escape Text | FR-TX-02, FR-TX-11, shared FR-PL requirements |
| UC-11 Unescape Text | FR-TX-03, FR-TX-11, shared FR-PL requirements |
| UC-12 Compare Lists | FR-TX-04–FR-TX-05, FR-TX-11, shared FR-PL requirements |
| UC-13 Analyze Text | FR-TX-06, FR-TX-11, shared FR-PL requirements |
| UC-14 Transform Text | FR-TX-07, FR-TX-11, shared FR-PL requirements |
| UC-15 Compare Text | FR-TX-08–FR-TX-11, shared FR-PL requirements |
| UC-16 Base64 Encode | FR-EN-01, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-17 Base64 Decode | FR-EN-02–FR-EN-03, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-18 Inspect Certificate | FR-EN-04, FR-EN-17, shared FR-PL requirements |
| UC-19 Convert Certificate | FR-EN-05, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-20 GZIP Compress | FR-EN-06, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-21 GZIP Decompress | FR-EN-07, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-22 HTML Encode | FR-EN-08, FR-EN-17, shared FR-PL requirements |
| UC-23 HTML Decode | FR-EN-09, FR-EN-17, shared FR-PL requirements |
| UC-24 Create and Sign JWT | FR-EN-10, FR-EN-12, FR-EN-17, shared FR-PL requirements |
| UC-25 Inspect and Verify JWT | FR-EN-11–FR-EN-12, FR-EN-17, shared FR-PL requirements |
| UC-26 Encode QR Code | FR-EN-13, FR-EN-17–FR-EN-18, shared FR-PL requirements |
| UC-27 Decode QR Code | FR-EN-14, FR-EN-17, shared FR-PL requirements |
| UC-28 URL Encode | FR-EN-15, FR-EN-17, shared FR-PL requirements |
| UC-29 URL Decode | FR-EN-16–FR-EN-17, shared FR-PL requirements |
| UC-30 Generate Hash | FR-GE-01–FR-GE-02, shared FR-PL requirements |
| UC-31 Generate Checksum | FR-GE-03, shared FR-PL requirements |
| UC-32 Generate Lorem Ipsum | FR-GE-04, shared FR-PL requirements |
| UC-33 Generate Password | FR-GE-05, shared FR-PL requirements |
| UC-34 Generate UUID or GUID | FR-GE-06–FR-GE-07, shared FR-PL requirements |
| UC-35 Generate Credit Card | FR-GE-08, FR-GE-10, FR-GE-13, shared FR-PL requirements |
| UC-36 Generate Identity Document | FR-GE-09–FR-GE-10, FR-GE-13, shared FR-PL requirements |
| UC-37 Generate Person | FR-GE-09–FR-GE-13, shared FR-PL requirements |
| UC-38 Encode with Cipher | FR-CA-01, FR-CA-03–FR-CA-04, FR-CA-08, shared FR-PL requirements |
| UC-39 Decode with Cipher | FR-CA-02–FR-CA-04, FR-CA-08, shared FR-PL requirements |
| UC-40 Encode with Alphabet | FR-CA-05, FR-CA-07–FR-CA-08, shared FR-PL requirements |
| UC-41 Decode Alphabet | FR-CA-06–FR-CA-08, shared FR-PL requirements |
| UC-42 Change Theme | FR-PL-07 |
| UC-43 Change Language | FR-PL-08 |
| UC-44 Check for Update | FR-UP-02–FR-UP-04, FR-UP-08 |
| UC-45 Apply Update | FR-UP-05–FR-UP-08 |
| UC-46 Publish Release (Operations document) | FR-UP-01 |
| UC-47 Create Project from Template | FR-DW-01, shared FR-PL requirements |
| UC-48 Type Periodic Commands | FR-DW-02, shared FR-PL requirements |
| UC-50 Clean .NET Build Artifacts | FR-DW-04 |
| UC-52 Bump .NET Project Version | FR-DW-06 |
| UC-53 Create .NET Release Tag | FR-DW-07, shared FR-PL requirements |
| UC-54 Scaffold NuGet Library Repository | FR-DW-08, shared FR-PL requirements |
| UC-56 Scaffold .NET Project | FR-DW-10, shared FR-PL requirements |
| UC-49 Build .NET Solution | FR-DW-03, shared FR-PL requirements |
| UC-51 Test .NET Projects with Coverage | FR-DW-05, shared FR-PL requirements |
| UC-55 Scaffold Minimal .NET Library Repository | FR-DW-09, shared FR-PL requirements |

For rows marked **shared FR-PL requirements**, the complete set is FR-PL-01
through FR-PL-06 and FR-PL-09 through FR-PL-11, as listed in each use case.

---

## 4. State Diagrams

### 4.1 Native Update Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Current
    Current --> UpdateAvailable : compatible release found
    UpdateAvailable --> Current : user declines
    UpdateAvailable --> Downloading : user accepts
    Downloading --> Verifying : download completes
    Downloading --> Current : download fails
    Verifying --> Installing : checksum matches
    Verifying --> Current : checksum fails
    Installing --> Updated : installation succeeds
    Installing --> Current : installation fails or rolls back
    Updated --> [*]
```

## UC-49 — Build .NET Solution

| Field | Value |
| --- | --- |
| Actors | Developer, local automation |
| Requirement | FR-DW-03 |
| Preconditions | Native Windows/Linux; a source directory containing a solution; .NET SDK on PATH. |
| Success | Restore (unless disabled) and every requested build complete with exit status zero. |

1. The actor selects a source directory (default `./src`), optional solution,
   Debug/Release configuration (default both), and optional no-restore mode.
2. Chimera validates the request, resolves exactly one `.sln` or the explicitly
   selected file within the chosen directory, and checks installed SDKs.
3. Chimera executes `dotnet restore` unless disabled, then `dotnet build` for
   Debug followed by Release, or the explicit configuration. No-restore mode
   passes `--no-restore` to each build.
4. Chimera streams bounded/redacted diagnostics and returns a structured result
   including the external exit status.

| Alternative | Outcome |
| --- | --- |
| AF-01: No solution or ambiguous discovery | Typed discovery failure; list available solution names; run no build. |
| AF-02: Invalid path/configuration or unavailable SDK | Typed validation/dependency failure; run no build. |
| AF-03: Restore/build failure | Stop immediately, retain bounded diagnostics, propagate non-success and external exit status. |
| AF-04: Cancellation | Terminate the owned process tree, stop subsequent commands, return cancelled. |
| AF-05: Web | Show a localized unsupported-target explanation with build disabled. |

Source parity: [PowerShell](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/build.ps1)
and [Python](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/build.py).

## UC-51 — Test .NET Projects with Coverage

| Field | Value |
| --- | --- |
| Actors | Developer, local automation |
| Requirement | FR-DW-05 |
| Preconditions | Windows/Linux; test projects; .NET SDK, XPlat collector, and ReportGenerator available. |
| Success | Every test project passes and HTML coverage output exists, or a documented successful no-test no-op. |

1. The actor selects a base directory or uses `./tests`.
2. Chimera resolves output paths and discovers test `.csproj` files recursively,
   excluding any Setup directory, generated outputs, and linked directory trees.
3. When projects exist, Chimera checks the SDK and ReportGenerator, proves both
   output roots remain within the project scope, and clears old output contents.
4. Chimera runs each project with JSON, LCOV, and Cobertura XPlat coverage,
   verifying that new coverage artifacts exist after each successful project.
5. Chimera generates an HTML ReportGenerator report and returns test results and
   report locations with bounded/redacted diagnostics.

| Alternative | Outcome |
| --- | --- |
| AF-01: No test project | Success with `noTests: true`; invoke no external tools and leave old output intact. |
| AF-02: SDK, collector, or ReportGenerator unavailable | Typed dependency failure naming the prerequisite; retain available diagnostics/artifacts. |
| AF-03: Test or report generation fails | Stop immediately; preserve test artifacts, diagnostic text, locations, and external exit status. |
| AF-04: Unsafe or inaccessible output | Reject cleanup outside the selected project scope; do not follow symlink/junction output roots. |
| AF-05: Cancellation | Terminate owned external process trees and prevent subsequent commands. |
| AF-06: Web | Localized explicit unsupported message; execution disabled. |

Defaults are `tests/TestResults` and `docs/coverage-report`. With an explicit
base, use `<base>/TestResults` and `<base>/coverage-report`.
Source parity: [PowerShell](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/test.ps1)
and [Python](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/test.py).

## UC-55 — Scaffold Minimal .NET Library Repository

| Field | Value |
| --- | --- |
| Actors | Developer, local automation |
| Requirement | FR-DW-09; business rule BR-DW-09 |
| Trigger | Actor requests a minimal library repository. |
| Preconditions | Windows/Linux desktop or CLI; an existing writable parent directory; destination does not exist. Scaffolding itself needs no SDK or network. |
| Success | An approved minimal .NET 10 solution and library, repository configuration, license, READMEs, and docs/tests placeholders exist; every created file and template version is reported. |

1. The actor supplies `RootFolder`, `SolutionName`, `ProjectName`, `Author`, and
   `Description` through fields/flags, or selects one JSON file containing them.
2. Chimera rejects mixed modes, malformed JSON, missing/invalid field values,
   invalid portable names, and existing or inaccessible destinations.
3. Chimera renders the versioned offline templates: `.editorconfig`, `.gitignore`,
   `.wakatime-project`, `LICENSE`, root and source READMEs,
   `src/<SolutionName>.sln`, `src/<ProjectName>/<ProjectName>.csproj`,
   `docs/.gitkeep`, and `tests/.gitkeep`. No NuGet metadata or test `.csproj` is
   generated.
4. Chimera validates the complete bundle, reserves the destination exclusively,
   writes through the shared scaffold writer, and verifies written content.
5. Chimera reports every created path and the pinned template version.

| Alternative | Outcome |
| --- | --- |
| AF-01: Mixed modes, missing/invalid values, malformed JSON, unknown CLI options | Typed validation failure with stable field identifiers, no rendering/writing. |
| AF-02: Existing destination, missing parent, or denied access | Typed access/conflict failure; preserve all existing content. |
| AF-03: Rendering, writing, or verification failure | Reject invalid bundles before writing; remove owned partial output when safe and report typed failure, retaining content whose ownership cannot be proven. |
| AF-04: Web | Explicit localized unsupported message; no native file creation. |

Native desktop and CLI share the parameter parser, minimal renderer,
`ScaffoldService`, and transactional native writer. English and Brazilian
Portuguese cover inputs and outcomes. Independent golden fixtures and real
Windows/Linux Debug/Release builds validate the generated solution.
Source parity: [PowerShell](https://github.com/artur-rios/dotnet-tools/blob/7cd0a4867dbbd0301ddb5e6a207fbb0b29c56998/commands/init-min.ps1)
and [Python](https://github.com/artur-rios/python-dotnet-tools/blob/c7255b386ca49a40cbafde7c6e4edd29b25fdebf/src/commands/init_min.py).
