// Before the page is drawn: the theme chosen earlier, and Ukrainian for a first visit from a browser that asks for it.
(() => {
  const root = document.documentElement;
  let look = null, lang = null;
  try { look = localStorage.getItem('site.look'); lang = localStorage.getItem('site.lang'); } catch { /* storage is off */ }
  if (['warm', 'dark', 'light'].includes(look)) root.dataset.look = look;
  if (!lang && root.dataset.kind === 'home' && root.lang === 'en' && navigator.languages.some((l) => /^uk/i.test(l))) location.replace(`uk/${location.hash}`);
})();
