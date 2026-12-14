-- Append the review to the homepage draft and publish it without releasing other draft edits.
DO $migration$
DECLARE
    review_item CONSTANT jsonb := jsonb_build_object(
        'name', 'Dr. Luc Biale',
        'role', 'Professor of Hospitality and AI',
        'review', 'I got to try some Indonesian coffee tonight, which was prepared by a lady from Sunda in Indonesia who did a fantastic barista job by doing this café latte for me.',
        'avatarSrc', '/assets/reviews/dr-luc-biale.webp',
        'videoSrc', '/assets/reviews/dr-luc-biale.mp4'
    );
    review_key CONSTANT jsonb := jsonb_build_array(jsonb_build_object('videoSrc', review_item->>'videoSrc'));
    homepage_id uuid;
    published_version_id uuid;
    published_snapshot jsonb;
    items_path text[];
    items jsonb;
    new_version_id uuid;
BEGIN
    SELECT page.id, page.published_version_id INTO STRICT homepage_id, published_version_id
    FROM cms_pages AS page
    WHERE slug = 'homepage' AND deleted_at IS NULL FOR UPDATE;

    UPDATE cms_contents AS content
    SET data = jsonb_set(content.data, '{items}',
            COALESCE(content.data->'items', '[]'::jsonb) || jsonb_build_array(review_item)),
        updated_at = now()
    FROM cms_sections AS section
    WHERE content.section_id = section.id AND section.page_id = homepage_id
      AND section.code = 'testimonials' AND section.deleted_at IS NULL
      AND NOT COALESCE(content.data->'items' @> review_key, false);

    SELECT snapshot INTO STRICT published_snapshot FROM cms_versions
    WHERE id = published_version_id;

    SELECT ARRAY['sections', (ordinal - 1)::text, 'data', 'items'] INTO STRICT items_path
    FROM jsonb_array_elements(published_snapshot->'sections') WITH ORDINALITY AS section(value, ordinal)
    WHERE value->>'code' = 'testimonials';

    items := COALESCE(published_snapshot #> items_path, '[]'::jsonb);
    IF items @> review_key THEN
        RETURN;
    END IF;

    INSERT INTO cms_versions (id, page_id, version_number, summary, snapshot, published_at)
    SELECT gen_random_uuid(), homepage_id, COALESCE(MAX(version_number), 0) + 1,
        'Homepage guest review: Dr. Luc Biale',
        jsonb_set(published_snapshot, items_path, items || jsonb_build_array(review_item)), now()
    FROM cms_versions WHERE page_id = homepage_id
    RETURNING id INTO new_version_id;

    UPDATE cms_pages SET published_version_id = new_version_id, updated_at = now()
    WHERE id = homepage_id;
END;
$migration$;
