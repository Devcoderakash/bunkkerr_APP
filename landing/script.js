(() => {
  const root = document.documentElement;
  const themeToggle = document.getElementById('themeToggle');
  const toastEl = document.getElementById('toast');
  let toastTimer = null;

  function showToast(message) {
    if (!toastEl) return;
    toastEl.textContent = message;
    toastEl.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      toastEl.hidden = true;
    }, 3200);
  }

  function applyTheme(theme) {
    root.setAttribute('data-theme', theme);
    if (themeToggle) {
      const isDark = theme === 'dark';
      themeToggle.querySelector('.theme-icon').textContent = isDark ? '☀️' : '🌙';
      themeToggle.setAttribute(
        'aria-label',
        isDark ? 'Switch to light theme' : 'Switch to dark theme'
      );
    }
  }

  const savedTheme = localStorage.getItem('bunkkerrs-theme');
  const systemDark =
    window.matchMedia &&
    window.matchMedia('(prefers-color-scheme: dark)').matches;
  applyTheme(savedTheme || (systemDark ? 'dark' : 'light'));

  if (themeToggle) {
    themeToggle.addEventListener('click', () => {
      const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      localStorage.setItem('bunkkerrs-theme', next);
      applyTheme(next);
    });
  }

  // Interactive phone preview WeekStrip
  const dayButtons = document.querySelectorAll('.day-pill');
  const vibeLabel = document.getElementById('previewVibeLabel');
  dayButtons.forEach((btn) => {
    btn.addEventListener('click', () => {
      dayButtons.forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
      if (vibeLabel && btn.dataset.vibe) {
        vibeLabel.textContent = btn.dataset.vibe;
      }
    });
  });

  // UI-only waitlist forms
  function wireWaitlist(formId, inputId, feedbackId) {
    const form = document.getElementById(formId);
    const input = document.getElementById(inputId);
    const feedback = document.getElementById(feedbackId);
    if (!form || !input || !feedback) return;

    form.addEventListener('submit', (event) => {
      event.preventDefault();
      const email = input.value.trim();
      const valid = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);

      feedback.classList.remove('success', 'error');
      if (!valid) {
        feedback.classList.add('error');
        feedback.textContent = 'Please enter a valid college email first.';
        input.focus();
        return;
      }

      feedback.classList.add('success');
      feedback.textContent = `You're on the list (${email})! Watch your inbox 🎉`;
      input.value = '';
      showToast('Added to campus waitlist 🎉');
    });
  }

  wireWaitlist('heroWaitlist', 'heroEmail', 'heroFeedback');
  wireWaitlist('footerWaitlist', 'footerEmail', 'footerFeedback');

  // Store badges ("Coming soon")
  document.querySelectorAll('.store-pill').forEach((btn) => {
    btn.addEventListener('click', () => {
      const store = btn.dataset.store || 'Mobile app';
      showToast(`${store} build coming soon — join the waitlist!`);
    });
  });

  // Accessible FAQ accordion
  document.querySelectorAll('.faq-trigger').forEach((trigger) => {
    trigger.addEventListener('click', () => {
      const expanded = trigger.getAttribute('aria-expanded') === 'true';
      const panel = trigger.nextElementSibling;
      trigger.setAttribute('aria-expanded', String(!expanded));
      if (panel) {
        panel.classList.toggle('open', !expanded);
      }
    });
  });
})();
