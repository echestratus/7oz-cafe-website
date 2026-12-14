-- Remove only this review, including if other homepage content has since been published.
DO $migration$
DECLARE
    review_asset CONSTANT text := '/assets/reviews/dr-luc-biale.mp4';
    review_key CONSTANT jsonb := jsonb_build_array(jsonb_build_object('videoSrc', review_asset));
    homepage_id uuid;
    published_version_id uuid;
    published_snapshot jsonb;
    items_path text[];
    items jsonb;
    new_version_id uuid;
BEGIN
    SELECT page.id, page.published_version_id INTO homepage_id, published_version_id
    FROM cms_pages AS page
    WHERE slug = 'homepage' AND deleted_at IS NULL FOR UPDATE;
    IF NOT FOUND THEN
        RETURN;
    END IF;

    UPDATE cms_contents AS content
    SET data = jsonb_set(content.data, '{items}', (
            SELECT COALESCE(jsonb_agg(value ORDER BY ordinal), '[]'::jsonb)
            FROM jsonb_array_elements(content.data->'items') WITH ORDINALITY AS item(value, ordinal)
            WHERE value->>'videoSrc' IS DISTINCT FROM review_asset
        )),
        updated_at = now()
    FROM cms_sections AS section
    WHERE content.section_id = section.id AND section.page_id = homepage_id
      AND section.code = 'testimonials' AND section.deleted_at IS NULL
      AND content.data->'items' @> review_key;

    SELECT snapshot INTO published_snapshot FROM cms_versions
    WHERE id = published_version_id;

    SELECT ARRAY['sections', (ordinal - 1)::text, 'data', 'items'] INTO items_path
    FROM jsonb_array_elements(published_snapshot->'sections') WITH ORDINALITY AS section(value, ordinal)
    WHERE value->>'code' = 'testimonials';

    items := COALESCE(published_snapshot #> items_path, '[]'::jsonb);
    IF NOT items @> review_key THEN
        RETURN;
    END IF;

    INSERT INTO cms_versions (id, page_id, version_number, summary, snapshot, published_at)
    SELECT gen_random_uuid(), homepage_id, COALESCE(MAX(version_number), 0) + 1,
        'Remove homepage guest review: Dr. Luc Biale',
        jsonb_set(published_snapshot, items_path, (
            SELECT COALESCE(jsonb_agg(value ORDER BY ordinal), '[]'::jsonb)
            FROM jsonb_array_elements(items) WITH ORDINALITY AS item(value, ordinal)
            WHERE value->>'videoSrc' IS DISTINCT FROM review_asset
        )), now()
    FROM cms_versions WHERE page_id = homepage_id
    RETURNING id INTO new_version_id;

    UPDATE cms_pages SET published_version_id = new_version_id, updated_at = now()
    WHERE id = homepage_id;
END;
$migration$;
