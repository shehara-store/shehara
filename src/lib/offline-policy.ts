/** Only public storefront documents may be stored; never account/payment HTML. */
export function isPublicStorePath(path: string): boolean {
  return /^(?:\/$|\/products\/?$|\/offers\/?$|\/product\/[^/]+\/?$|\/category\/[^/]+\/?$)/.test(path);
}

export function isOfflinePreviewHost(host: string): boolean {
  const hostname = host.toLowerCase();
  const domains = ['lovable.app', 'gpt-eng.com', 'gptengineer.run'];
  const label = hostname.split('.')[0] ?? '';
  return domains.some(domain => hostname.endsWith(`.${domain}`) &&
    (/^(?:id-preview|preview)(?:-[a-z0-9]+)?--.+$/.test(label) || /^project--.+-dev$/.test(label))) ||
    ['lovableproject.com', 'lovableproject-dev.com', 'beta.lovable.dev'].some(domain => hostname === domain || hostname.endsWith(`.${domain}`));
}
