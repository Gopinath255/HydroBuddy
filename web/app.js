// AquaVibe Core Web Controller
const generate30sPattern = () => {
  const p = [];
  for (let i = 0; i < 20; i++) {
    p.push(1000); // 1000ms buzz
    p.push(500);  // 500ms pause
  }
  return p; // total 30,000ms = exactly 30 seconds
};

const VIBRATION_PATTERNS = {
  thirtySeconds: { name: '30-Second Alarm (Continuous Pulse)', pattern: generate30sPattern(), duration: 30 },
  gentle: { name: 'Gentle Tap', pattern: [200], duration: 1 },
  double: { name: 'Double Pulse', pattern: [250, 200, 250], duration: 1 },
  wave: { name: 'Hydration Wave', pattern: [150, 100, 250, 100, 400], duration: 1 },
  strong: { name: 'Strong Alert', pattern: [700, 300, 700], duration: 2 }
};

const DEFAULT_SETTINGS = {
  enabled: true,
  startTime: '08:00',
  endTime: '22:00',
  intervalMins: 60,
  patternKey: 'thirtySeconds',
  goalMl: 2000,
  sound: false,
  vibrationDuration: 30
};

class AquaVibeApp {
  constructor() {
    this.settings = this.loadSettings();
    this.intakeMl = this.loadTodayIntake();
    this.timerId = null;
    this.alarmCountdownInterval = null;
    this.remainingAlarmSeconds = 30;

    this.initElements();
    this.initEventListeners();
    this.initServiceWorker();
    this.updateUI();
    this.scheduleNextReminder();
  }

  loadSettings() {
    try {
      const stored = localStorage.getItem('aquavibe_settings');
      return stored ? { ...DEFAULT_SETTINGS, ...JSON.parse(stored) } : { ...DEFAULT_SETTINGS };
    } catch {
      return { ...DEFAULT_SETTINGS };
    }
  }

  saveSettings() {
    localStorage.setItem('aquavibe_settings', JSON.stringify(this.settings));
  }

  loadTodayIntake() {
    const today = new Date().toISOString().split('T')[0];
    const stored = localStorage.getItem(`aquavibe_intake_${today}`);
    return stored ? parseInt(stored, 10) : 0;
  }

  saveTodayIntake() {
    const today = new Date().toISOString().split('T')[0];
    localStorage.setItem(`aquavibe_intake_${today}`, this.intakeMl.toString());
  }

  initElements() {
    this.reminderToggle = document.getElementById('reminderToggle');
    this.statusTitle = document.getElementById('statusTitle');
    this.statusSubtitle = document.getElementById('statusSubtitle');
    this.nextReminderTime = document.getElementById('nextReminderTime');
    this.testBuzzBtn = document.getElementById('testBuzzBtn');

    this.gaugeFill = document.getElementById('gaugeFill');
    this.currentAmountText = document.getElementById('currentAmount');
    this.goalInfoText = document.getElementById('goalInfo');

    this.add250Btn = document.getElementById('add250Btn');
    this.add500Btn = document.getElementById('add500Btn');
    this.resetBtn = document.getElementById('resetBtn');

    // Active 30-Second Alarm Modal
    this.alarmModal = document.getElementById('alarmModal');
    this.alarmSecondsText = document.getElementById('alarmSeconds');
    this.alarmProgressBar = document.getElementById('alarmProgressBar');
    this.stopAlarmBtn = document.getElementById('stopAlarmBtn');

    // Settings Modal
    this.settingsBtn = document.getElementById('settingsBtn');
    this.settingsModal = document.getElementById('settingsModal');
    this.closeModalBtn = document.getElementById('closeModalBtn');
    this.saveSettingsBtn = document.getElementById('saveSettingsBtn');
    this.startTimeInput = document.getElementById('startTimeInput');
    this.endTimeInput = document.getElementById('endTimeInput');
    this.goalSlider = document.getElementById('goalSlider');
    this.goalSliderValue = document.getElementById('goalSliderValue');
    this.toast = document.getElementById('toast');
  }

  initEventListeners() {
    this.reminderToggle.addEventListener('change', (e) => {
      this.settings.enabled = e.target.checked;
      this.saveSettings();
      this.updateUI();
      this.scheduleNextReminder();
      this.showToast(this.settings.enabled ? 'Hourly 30s vibration reminders active (8 AM - 10 PM)!' : 'Reminders paused.');
    });

    this.testBuzzBtn.addEventListener('click', () => {
      this.start30SecondAlarm();
    });

    this.stopAlarmBtn.addEventListener('click', () => {
      this.stop30SecondAlarm();
      this.addIntake(250); // Auto log 1 glass on acknowledging reminder
      this.showToast('Vibration stopped. Logged +250 ml!');
    });

    this.add250Btn.addEventListener('click', () => this.addIntake(250));
    this.add500Btn.addEventListener('click', () => this.addIntake(500));
    this.resetBtn.addEventListener('click', () => {
      if (confirm("Reset today's water intake counter to 0 ml?")) {
        this.intakeMl = 0;
        this.saveTodayIntake();
        this.updateUI();
        this.showToast('Intake reset to 0 ml');
      }
    });

    // Settings Modal
    this.settingsBtn.addEventListener('click', () => this.openSettingsModal());
    this.closeModalBtn.addEventListener('click', () => this.closeSettingsModal());
    this.saveSettingsBtn.addEventListener('click', () => this.saveModalSettings());

    // Interval chips
    document.querySelectorAll('.chip-btn').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        document.querySelectorAll('.chip-btn').forEach((c) => c.classList.remove('active'));
        e.target.classList.add('active');
        this.selectedInterval = parseInt(e.target.dataset.mins, 10);
      });
    });

    // Vibration pattern options
    document.querySelectorAll('.vib-option').forEach((opt) => {
      opt.addEventListener('click', (e) => {
        if (e.target.classList.contains('vib-preview-icon') || e.target.closest('.vib-preview-icon')) {
          const key = opt.dataset.key;
          this.triggerVibration(key);
          return;
        }
        document.querySelectorAll('.vib-option').forEach((o) => {
          o.classList.remove('selected');
          o.querySelector('input[type="radio"]').checked = false;
        });
        opt.classList.add('selected');
        opt.querySelector('input[type="radio"]').checked = true;
        this.selectedPatternKey = opt.dataset.key;
      });
    });

    this.goalSlider.addEventListener('input', (e) => {
      this.goalSliderValue.textContent = `${e.target.value} ml`;
    });
  }

  async initServiceWorker() {
    if ('serviceWorker' in navigator) {
      try {
        await navigator.serviceWorker.register('sw.js');
      } catch (err) {
        console.warn('Service worker registration failed:', err);
      }
    }
  }

  triggerVibration(patternKey) {
    const item = VIBRATION_PATTERNS[patternKey] || VIBRATION_PATTERNS.thirtySeconds;
    if ('vibrate' in navigator) {
      navigator.vibrate(item.pattern);
    }
    if (this.settings.sound) {
      this.playChime();
    }
  }

  stopVibrationHardware() {
    if ('vibrate' in navigator) {
      navigator.vibrate(0); // Immediately ceases vibration
    }
  }

  start30SecondAlarm() {
    this.stop30SecondAlarm(); // Reset if already active

    this.remainingAlarmSeconds = 30;
    this.triggerVibration('thirtySeconds');

    this.alarmSecondsText.textContent = '30s';
    this.alarmProgressBar.style.width = '100%';
    this.alarmModal.classList.add('open');

    this.alarmCountdownInterval = setInterval(() => {
      this.remainingAlarmSeconds--;
      this.alarmSecondsText.textContent = `${this.remainingAlarmSeconds}s`;
      const pct = (this.remainingAlarmSeconds / 30) * 100;
      this.alarmProgressBar.style.width = `${pct}%`;

      if (this.remainingAlarmSeconds <= 0) {
        this.stop30SecondAlarm();
        this.showToast('30-second vibration finished.');
      }
    }, 1000);
  }

  stop30SecondAlarm() {
    if (this.alarmCountdownInterval) {
      clearInterval(this.alarmCountdownInterval);
      this.alarmCountdownInterval = null;
    }
    this.stopVibrationHardware();
    this.alarmModal.classList.remove('open');
  }

  playChime() {
    try {
      const audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      const osc = audioCtx.createOscillator();
      const gain = audioCtx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(587.33, audioCtx.currentTime); // D5
      osc.frequency.exponentialRampToValueAtTime(880, audioCtx.currentTime + 0.3); // A5
      gain.gain.setValueAtTime(0.2, audioCtx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, audioCtx.currentTime + 0.6);
      osc.connect(gain);
      gain.connect(audioCtx.destination);
      osc.start();
      osc.stop(audioCtx.currentTime + 0.6);
    } catch (_) {}
  }

  addIntake(amount) {
    this.intakeMl += amount;
    this.saveTodayIntake();
    this.updateUI();
    this.triggerVibration('gentle');
    this.showToast(`+${amount} ml added! Great job 💧`);
  }

  updateUI() {
    this.reminderToggle.checked = this.settings.enabled;
    this.statusTitle.textContent = this.settings.enabled ? 'Hourly Reminders Active' : 'Reminders Paused';
    this.statusSubtitle.textContent = `${this.formatTime12(this.settings.startTime)} - ${this.formatTime12(this.settings.endTime)} (30s vibration • ${this.settings.intervalMins}m)`;

    // Update Progress Gauge
    const progress = Math.min(this.intakeMl / this.settings.goalMl, 1.0);
    const circumference = 565; // 2 * PI * 90
    const offset = circumference - progress * circumference;
    this.gaugeFill.style.strokeDashoffset = offset;

    this.currentAmountText.textContent = `${this.intakeMl} ml`;
    const pct = Math.round(progress * 100);
    this.goalInfoText.textContent = `Goal: ${this.settings.goalMl} ml (${pct}%)`;

    // Next reminder text
    this.nextReminderTime.textContent = this.computeNextSlotDescription();
  }

  computeNextSlotDescription() {
    if (!this.settings.enabled) return 'Reminders Paused';

    const now = new Date();
    const currentMins = now.getHours() * 60 + now.getMinutes();

    const [startH, startM] = this.settings.startTime.split(':').map(Number);
    const [endH, endM] = this.settings.endTime.split(':').map(Number);
    const startMins = startH * 60 + startM;
    const endMins = endH * 60 + endM;

    // Check slots
    for (let m = startMins; m <= endMins; m += this.settings.intervalMins) {
      if (m > currentMins) {
        const h = Math.floor(m / 60);
        const min = m % 60;
        return `Today at ${this.formatHourMin(h, min)}`;
      }
    }

    return `Tomorrow at ${this.formatHourMin(startH, startM)}`;
  }

  scheduleNextReminder() {
    if (this.timerId) clearTimeout(this.timerId);
    if (!this.settings.enabled) return;

    const now = new Date();
    const currentMins = now.getHours() * 60 + now.getMinutes();

    const [startH, startM] = this.settings.startTime.split(':').map(Number);
    const [endH, endM] = this.settings.endTime.split(':').map(Number);
    const startMins = startH * 60 + startM;
    const endMins = endH * 60 + endM;

    let targetMins = null;
    let isTomorrow = false;

    for (let m = startMins; m <= endMins; m += this.settings.intervalMins) {
      if (m > currentMins) {
        targetMins = m;
        break;
      }
    }

    if (targetMins === null) {
      // Schedule next day start time
      targetMins = startMins;
      isTomorrow = true;
    }

    const targetDate = new Date();
    if (isTomorrow) targetDate.setDate(targetDate.getDate() + 1);
    targetDate.setHours(Math.floor(targetMins / 60), targetMins % 60, 0, 0);

    const msUntilTarget = Math.max(1000, targetDate.getTime() - now.getTime());

    this.timerId = setTimeout(() => {
      this.onReminderFired();
      this.scheduleNextReminder();
    }, msUntilTarget);
  }

  async onReminderFired() {
    this.start30SecondAlarm();

    // Send push notification if permission granted
    if ('Notification' in window && Notification.permission === 'granted') {
      const reg = await navigator.serviceWorker.getRegistration();
      if (reg) {
        reg.showNotification('💧 Time to Drink Water!', {
          body: 'Vibrating for 30 seconds. Take a sip of water now to stay hydrated!',
          vibrate: VIBRATION_PATTERNS.thirtySeconds.pattern,
          tag: 'water-alert',
          renotify: true,
          requireInteraction: true
        });
      }
    }

    this.updateUI();
  }

  openSettingsModal() {
    this.startTimeInput.value = this.settings.startTime;
    this.endTimeInput.value = this.settings.endTime;
    this.selectedInterval = this.settings.intervalMins;
    this.selectedPatternKey = this.settings.patternKey;

    document.querySelectorAll('.chip-btn').forEach((btn) => {
      btn.classList.toggle('active', parseInt(btn.dataset.mins, 10) === this.settings.intervalMins);
    });

    document.querySelectorAll('.vib-option').forEach((opt) => {
      const isMatch = opt.dataset.key === this.settings.patternKey;
      opt.classList.toggle('selected', isMatch);
      opt.querySelector('input[type="radio"]').checked = isMatch;
    });

    this.goalSlider.value = this.settings.goalMl;
    this.goalSliderValue.textContent = `${this.settings.goalMl} ml`;

    this.settingsModal.classList.add('open');

    if ('Notification' in window && Notification.permission === 'default') {
      Notification.requestPermission();
    }
  }

  closeSettingsModal() {
    this.settingsModal.classList.remove('open');
  }

  saveModalSettings() {
    this.settings.startTime = this.startTimeInput.value || '08:00';
    this.settings.endTime = this.endTimeInput.value || '22:00';
    this.settings.intervalMins = this.selectedInterval || 60;
    this.settings.patternKey = this.selectedPatternKey || 'thirtySeconds';
    this.settings.goalMl = parseInt(this.goalSlider.value, 10) || 2000;

    this.saveSettings();
    this.closeSettingsModal();
    this.updateUI();
    this.scheduleNextReminder();
    this.showToast('Reminder schedule & 30s vibration updated!');
  }

  formatHourMin(h, m) {
    const period = h >= 12 ? 'PM' : 'AM';
    const hour12 = h % 12 === 0 ? 12 : h % 12;
    const minStr = m.toString().padLeft ? m.toString().padStart(2, '0') : (m < 10 ? '0' + m : m);
    return `${hour12}:${minStr} ${period}`;
  }

  formatTime12(timeStr) {
    if (!timeStr) return '';
    const [h, m] = timeStr.split(':').map(Number);
    return this.formatHourMin(h, m);
  }

  showToast(msg) {
    this.toast.textContent = msg;
    this.toast.classList.add('show');
    setTimeout(() => this.toast.classList.remove('show'), 2500);
  }
}

window.addEventListener('DOMContentLoaded', () => {
  window.aquaApp = new AquaVibeApp();
});
