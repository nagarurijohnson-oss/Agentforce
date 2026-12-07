-- Corvallen_Website_Retriever: query template (same shape and placeholders as KA_CRA_Scholarship_Knowledge).
-- Search index: Corvallen_Web_Index (READY, hybrid). Source DMO: Corvallen_Website_Content__dlm (sitemap stream).
-- :"_PREFILTER_EXPRESSION" is fixed (not dynamic) to the public site prefix, so no caller can widen it:
--   URL__c LIKE 'https://nagarurijohnson-oss.github.io/corvallen-university-site/%'
-- Output aliases used by CRA_Website_Answer: Score, Chunk, Title, URL, SourceRecordId.
-- Tested 2026-12-07 with the placeholders substituted (Data Cloud SQL, read-only): see ../2026-12-07 design doc.
SELECT
    "v"."hybrid_score__c" AS "Score",
    "c"."Chunk__c" AS "Chunk",
    "c"."SourceRecordId__c" AS "SourceRecordId",
    "c"."RecordId__c" AS "RecordId",
    "p"."Title__c" AS "Title",
    "p"."URL__c" AS "URL"
FROM
    hybrid_search(
        TABLE("Corvallen_Web_Index_index__dlm"),
            :"_SEARCH_STRING",
            :"_PREFILTER_EXPRESSION",
            30
    ) AS "v"
        INNER JOIN "Corvallen_Web_Index_chunk__dlm" AS "c" ON "c"."RecordId__c" = "v"."RecordId__c"
        INNER JOIN "Corvallen_Website_Content__dlm" AS "p" ON "c"."SourceRecordId__c" = "p"."ExternalSourceId__c"
ORDER BY "Score" DESC
    LIMIT {!$_NUM_OF_RESULTS}
