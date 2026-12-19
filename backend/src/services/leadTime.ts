// Part B can add a measured estimate from completed purchases here.
// Zero is a same-day delivery, so only null or undefined means "use usual".
export function effectiveLeadTime(
  override: number | null | undefined,
  usual: number,
): number {
  return override ?? usual;
}
