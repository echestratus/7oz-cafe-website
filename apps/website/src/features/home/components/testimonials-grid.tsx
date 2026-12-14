'use client';

import { useEffect, useId, useRef, useState } from 'react';

import { Button } from '@/components/ui/button';
import { TestimonialCard, type TestimonialItem } from '@/features/home/components/testimonial-card';

const REVIEWS_PER_BATCH = 3;

export function TestimonialsGrid({ items }: { items: TestimonialItem[] }) {
  const gridId = useId();
  const gridRef = useRef<HTMLUListElement>(null);
  const nextReviewIndex = useRef<number | null>(null);
  const [visibleCount, setVisibleCount] = useState(REVIEWS_PER_BATCH);
  const hasMore = visibleCount < items.length;

  function showMore() {
    nextReviewIndex.current = visibleCount;
    setVisibleCount(visibleCount + REVIEWS_PER_BATCH);
  }

  useEffect(() => {
    const index = nextReviewIndex.current;
    if (index === null) {
      return;
    }

    nextReviewIndex.current = null;
    const firstNewReview = gridRef.current?.children.item(index);
    if (firstNewReview instanceof HTMLElement) {
      firstNewReview.focus();
    }
  }, [visibleCount]);

  return (
    <div className="space-y-10">
      <ul id={gridId} ref={gridRef} className="grid gap-10 sm:grid-cols-2 lg:grid-cols-3 lg:gap-8">
        {items.slice(0, visibleCount).map((item, index) => (
          <li
            key={`${item.name}-${index}`}
            tabIndex={-1}
            className="scroll-mt-28 rounded-media focus:outline-2 focus:outline-offset-4 focus:outline-primary"
          >
            <TestimonialCard item={item} />
          </li>
        ))}
      </ul>
      {hasMore ? (
        <div className="flex justify-center">
          <Button variant="outline" aria-controls={gridId} onClick={showMore}>
            Show more reviews
          </Button>
        </div>
      ) : null}
    </div>
  );
}
