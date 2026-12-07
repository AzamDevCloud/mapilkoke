export const validateCategoryName = (body: unknown): string | null => {
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    return null;
  }

  const nama = (body as Record<string, unknown>).nama;
  if (typeof nama !== "string") {
    return null;
  }

  const trimmedNama = nama.trim();
  return trimmedNama.length > 0 ? trimmedNama : null;
};

export const parseCategoryId = (id: unknown): number | null => {
  if (typeof id !== "string" || !/^[1-9]\d*$/.test(id)) {
    return null;
  }

  const parsedId = Number(id);
  return Number.isSafeInteger(parsedId) ? parsedId : null;
};
