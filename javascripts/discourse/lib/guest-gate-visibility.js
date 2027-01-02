export function matchesGateVisibility(url) {
  const path = normalizePath(url);
  const showPatterns = splitPatterns(settings.url_for_show);
  const hidePatterns = splitPatterns(settings.url_for_hide);

  const shouldShow =
    showPatterns.length === 0 ||
    showPatterns.some((pattern) => matchesPattern(path, pattern));
  const shouldHide = hidePatterns.some((pattern) => matchesPattern(path, pattern));

  return shouldShow && !shouldHide;
}

function splitPatterns(value) {
  if (!value) {
    return [];
  }

  return value
    .split("|")
    .map((pattern) => normalizePath(pattern.trim()))
    .filter(Boolean);
}

function normalizePath(value) {
  if (!value) {
    return "/";
  }

  try {
    const url = new URL(value, window.location.origin);
    return url.pathname + url.search + url.hash;
  } catch {
    return value.startsWith("/") ? value : `/${value}`;
  }
}

function matchesPattern(path, pattern) {
  if (pattern === "*") {
    return true;
  }

  if (pattern.endsWith("*")) {
    return path.startsWith(pattern.slice(0, -1));
  }

  return path === pattern;
}
