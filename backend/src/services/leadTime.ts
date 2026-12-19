// Zero is a same-day delivery, so only null or undefined means "use usual".
export function effectiveLeadTime(
  override: number | null | undefined,
  usual: number,
): number {
  return override ?? usual;
}
export const dayMs = 86400000;
export function measuredLeadTime(
  rows: { actualLeadTimeDays: number | null }[],
) {
  const days = rows
    .flatMap((r) =>
      r.actualLeadTimeDays === null ? [] : [r.actualLeadTimeDays],
    )
    .slice(0, 5);
  return days.length ? days.reduce((a, b) => a + b, 0) / days.length : null;
}
