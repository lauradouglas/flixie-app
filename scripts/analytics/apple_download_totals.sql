-- Aggregate store reports, not app analytics. Revisions replace whole report days.
WITH latest_reports AS (
    SELECT date, max(processing_date) AS latest_processing_date
    FROM appstoreconnect.flixie_apple.analytics_app_store_downloads
    WHERE app_id = '6779375028'
    GROUP BY date
)
SELECT
    d.date AS report_date,
    coalesce(sumIf(d.counts, d.download_type = 'First-time download'), 0) AS first_time_downloads,
    coalesce(sumIf(d.counts, d.download_type = 'Redownload'), 0) AS redownloads,
    max(d.processing_date) AS processing_date
FROM appstoreconnect.flixie_apple.analytics_app_store_downloads AS d
INNER JOIN latest_reports AS l
    ON d.date = l.date AND d.processing_date = l.latest_processing_date
WHERE d.app_id = '6779375028'
GROUP BY d.date
ORDER BY report_date DESC
LIMIT 7
