// =============================================
// ESTADO GLOBAL
// =============================================
const API = '';  // Mismo origen - el backend sirve el frontend
let token = localStorage.getItem('mt_token') || '';
let currentUser = null;

// Estado del juego
let words = [];
let currentWordIndex = 0;
let currentLetterIndex = 0;
let startTime = null;
let timerInterval = null;
let selectedTime = 15;
let timeLeft = 15;
let totalTyped = 0;
let correctChars = 0;
let errorCount = 0;
let gameActive = false;
let gameFinished = false;
let completedWords = 0;

// Palabras en español para el juego
const WORD_LIST = [
  'el','la','de','que','y','a','en','un','ser','se','no','haber','por','con','su',
  'para','como','estar','tener','le','lo','todo','pero','más','hacer','o','poder',
  'decir','este','ir','otro','ese','si','me','ya','ver','porque','dar','cuando',
  'él','muy','sin','vez','mucho','saber','qué','sobre','mi','alguno','mismo',
  'yo','también','hasta','año','dos','querer','entre','así','primero','desde',
  'grande','eso','ni','nos','llegar','pasar','tiempo','ella','sí','día','uno',
  'bien','poco','deber','entonces','poner','cosa','tanto','hombre','parecer',
  'nuestro','tan','donde','ahora','parte','después','vida','quedar','siempre',
  'creer','hablar','llevar','dejar','nada','cada','seguir','menos','nuevo',
  'encontrar','solo','mientras','conocer','lugar','ciudad','trabajo','mundo',
  'casa','persona','agua','amor','tiempo','forma','sistema','caso','libro',
  'punto','mano','tipo','derecho','país','mes','parte','entre','dentro','bajo',
  'mejor','segundo','propio','mejor','igual','final','primer','mayor','único',
  'tal','señor','medio','siguiente','último','diferente','posible','general',
  'político','social','económico','nacional','público','privado','humano',
  'negro','blanco','rojo','verde','azul','madre','padre','niño','mujer','hombre',
];

// =============================================
// PARTÍCULAS AUTH
// =============================================
function initParticles() {
  const particlesContainer = document.getElementById('particles-container');
  if (!particlesContainer) return;
  for (let i = 0; i < 20; i++) {
    const particleElement = document.createElement('div');
    particleElement.classList.add('particle');
    const particleSize = Math.random() * 4 + 2;
    particleElement.style.cssText = `
      width: ${particleSize}px; height: ${particleSize}px;
      left: ${Math.random() * 100}%;
      bottom: -10px;
      animation-duration: ${Math.random() * 10 + 8}s;
      animation-delay: ${Math.random() * 8}s;
      opacity: 0;
    `;
    particlesContainer.appendChild(particleElement);
  }
}

// =============================================
// AUTH
// =============================================
function switchTab(tab) {
  document.getElementById('login-form').classList.toggle('hidden', tab !== 'login');
  document.getElementById('register-form').classList.toggle('hidden', tab !== 'register');
  document.getElementById('tab-login').classList.toggle('active', tab === 'login');
  document.getElementById('tab-register').classList.toggle('active', tab === 'register');
  clearErrors();
}

function clearErrors() {
  ['login-error', 'register-error'].forEach(errorId => {
    const errorElement = document.getElementById(errorId);
    errorElement.textContent = '';
    errorElement.classList.add('hidden');
  });
}

function showError(errorId, errorMessage) {
  const errorElement = document.getElementById(errorId);
  errorElement.textContent = errorMessage;
  errorElement.classList.remove('hidden');
}

function setLoading(buttonId, isLoading) {
  const buttonElement = document.getElementById(buttonId);
  const buttonText = buttonElement.querySelector('.btn-text');
  const buttonLoader = buttonElement.querySelector('.btn-loader');
  buttonElement.disabled = isLoading;
  buttonText.classList.toggle('hidden', isLoading);
  buttonLoader.classList.toggle('hidden', !isLoading);
}

function togglePassword(inputId) {
  const input = document.getElementById(inputId);
  input.type = input.type === 'password' ? 'text' : 'password';
}

async function handleLogin(event) {
  event.preventDefault();
  clearErrors();
  const email = document.getElementById('login-email').value.trim();
  const password = document.getElementById('login-password').value;
  setLoading('login-btn', true);
  try {
    const response = await fetch(`${API}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    });
    const data = await response.json();
    if (!response.ok) throw new Error(data.error || 'Error al iniciar sesión');
    token = data.token;
    localStorage.setItem('mt_token', token);
    currentUser = data.user;
    goToGame();
  } catch (error) {
    showError('login-error', error.message);
  } finally {
    setLoading('login-btn', false);
  }
}

async function handleRegister(event) {
  event.preventDefault();
  clearErrors();
  const name = document.getElementById('reg-name').value.trim();
  const email = document.getElementById('reg-email').value.trim();
  const password = document.getElementById('reg-password').value;
  setLoading('register-btn', true);
  try {
    const response = await fetch(`${API}/api/auth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name, email, password }),
    });
    const data = await response.json();
    if (!response.ok) throw new Error(data.error || 'Error al registrarse');
    token = data.token;
    localStorage.setItem('mt_token', token);
    currentUser = data.user;
    goToGame();
    showToast('¡Cuenta creada! Bienvenido a MonkeyType 🐒', 'success');
  } catch (error) {
    showError('register-error', error.message);
  } finally {
    setLoading('register-btn', false);
  }
}

function logout() {
  token = '';
  currentUser = null;
  localStorage.removeItem('mt_token');
  stopTimer();
  goToAuth();
  showToast('Sesión cerrada');
}

// =============================================
// NAVEGACIÓN ENTRE PÁGINAS
// =============================================
function goToAuth() {
  document.getElementById('auth-page').classList.add('active');
  document.getElementById('auth-page').classList.remove('hidden');
  document.getElementById('game-page').classList.remove('active');
  document.getElementById('game-page').classList.add('hidden');
}

function goToGame() {
  document.getElementById('auth-page').classList.remove('active');
  document.getElementById('auth-page').classList.add('hidden');
  document.getElementById('game-page').classList.add('active');
  document.getElementById('game-page').classList.remove('hidden');
  if (currentUser) {
    document.getElementById('nav-username').textContent = currentUser.name || '';
  }
  initGame();
}

// =============================================
// JUEGO — LÓGICA PRINCIPAL
// =============================================
function generateWords(count) {
  const pool = [...WORD_LIST];
  const result = [];
  for (let i = 0; i < count; i++) {
    result.push(pool[Math.floor(Math.random() * pool.length)]);
  }
  return result;
}

function initGame() {
  stopTimer();
  words = generateWords(150);
  currentWordIndex = 0;
  currentLetterIndex = 0;
  startTime = null;
  timeLeft = selectedTime;
  totalTyped = 0;
  correctChars = 0;
  errorCount = 0;
  gameActive = false;
  gameFinished = false;
  completedWords = 0;

  document.getElementById('timer-display').textContent = selectedTime;
  document.getElementById('timer-display').closest('.stat-timer').classList.remove('warning');
  document.getElementById('live-wpm').textContent = '0';
  document.getElementById('live-acc').textContent = '100%';
  document.getElementById('results-panel').classList.add('hidden');
  document.getElementById('typing-container').style.display = 'block';
  document.getElementById('stats-bar').style.display = 'flex';
  document.getElementById('hint-text').style.opacity = '1';

  renderWords();
  positionCaret();
  document.getElementById('typing-container').focus();
}

function renderWords() {
  const display = document.getElementById('words-display');
  display.innerHTML = '';
  display.style.top = '0px';

  words.forEach((word, wi) => {
    const wordEl = document.createElement('span');
    wordEl.classList.add('word');
    wordEl.dataset.index = wi;

    word.split('').forEach((char, li) => {
      const letterEl = document.createElement('span');
      letterEl.classList.add('letter');
      letterEl.dataset.word = wi;
      letterEl.dataset.letter = li;
      letterEl.textContent = char;
      wordEl.appendChild(letterEl);
    });

    // Extra space visual entre palabras
    const space = document.createElement('span');
    space.classList.add('letter', 'space');
    space.dataset.word = wi;
    space.dataset.letter = word.length;
    space.innerHTML = '&nbsp;';
    wordEl.appendChild(space);

    display.appendChild(wordEl);
  });
}

function getCurrentWordEl() {
  return document.querySelector(`.word[data-index="${currentWordIndex}"]`);
}

function getCurrentLetterEl() {
  const wordEl = getCurrentWordEl();
  if (!wordEl) return null;
  return wordEl.children[currentLetterIndex] || null;
}

function positionCaret() {
  const caret = document.getElementById('caret');
  const container = document.getElementById('typing-container');
  const display = document.getElementById('words-display');

  const letterEl = getCurrentLetterEl();
  const wordEl = getCurrentWordEl();

  if (!letterEl && !wordEl) return;

  const target = letterEl || wordEl;
  const containerRect = container.getBoundingClientRect();
  const displayRect = display.getBoundingClientRect();
  const targetRect = target.getBoundingClientRect();

  const top = targetRect.top - displayRect.top + display.offsetTop;
  const left = letterEl
    ? targetRect.left - containerRect.left
    : (wordEl.getBoundingClientRect().right - containerRect.left);

  caret.style.top = `${top + (targetRect.height - 28) / 2}px`;
  caret.style.left = `${left}px`;

  // Scroll automático de líneas
  const LINE_HEIGHT = 46; // px por línea aproximado
  const currentLine = Math.floor(top / LINE_HEIGHT);
  if (currentLine >= 2) {
    display.style.top = `-${(currentLine - 1) * LINE_HEIGHT}px`;
  }
}

function selectTime(timeInSeconds) {
  selectedTime = timeInSeconds;
  document.querySelectorAll('.time-btn').forEach(buttonElement => {
    buttonElement.classList.toggle('active', parseInt(buttonElement.dataset.time) === timeInSeconds);
  });
  resetGame();
}

function startTimer() {
  if (timerInterval) return;
  startTime = Date.now();
  timerInterval = setInterval(() => {
    timeLeft--;
    const timerEl = document.getElementById('timer-display');
    timerEl.textContent = timeLeft;
    if (timeLeft <= 5) {
      timerEl.closest('.stat-timer').classList.add('warning');
    }
    updateLiveStats();
    if (timeLeft <= 0) finishGame();
  }, 1000);
}

function stopTimer() {
  clearInterval(timerInterval);
  timerInterval = null;
}

function updateLiveStats() {
  if (!startTime) return;
  const elapsed = (Date.now() - startTime) / 1000 / 60; // minutos
  const wpm = elapsed > 0 ? Math.round(correctChars / 5 / elapsed) : 0;
  const acc = totalTyped > 0 ? Math.round((correctChars / totalTyped) * 100) : 100;
  document.getElementById('live-wpm').textContent = wpm;
  document.getElementById('live-acc').textContent = `${acc}%`;
}

function handleKeydown(event) {
  if (gameFinished) {
    if (event.key === 'Tab') { event.preventDefault(); restartGame(); }
    return;
  }

  if (event.key === 'Tab') {
    event.preventDefault();
    resetGame();
    return;
  }

  if (event.ctrlKey || event.altKey || event.metaKey) return;

  if (event.key.length === 1 || event.key === 'Backspace') {
    event.preventDefault();

    if (!gameActive && event.key !== 'Backspace') {
      gameActive = true;
      document.getElementById('hint-text').style.opacity = '0';
      document.getElementById('caret').classList.add('typing');
      startTimer();
    }

    if (event.key === 'Backspace') {
      handleBackspace();
    } else if (event.key === ' ') {
      handleSpace();
    } else {
      handleChar(event.key);
    }

    positionCaret();
    updateLiveStats();
  }
}

function handleChar(char) {
  const wordEl = getCurrentWordEl();
  if (!wordEl) return;

  const word = words[currentWordIndex];
  totalTyped++;

  if (currentLetterIndex < word.length) {
    const letterEl = wordEl.children[currentLetterIndex];
    if (char === word[currentLetterIndex]) {
      letterEl.className = 'letter correct';
      correctChars++;
    } else {
      letterEl.className = 'letter incorrect';
      errorCount++;
    }
    currentLetterIndex++;
  } else {
    // Letra extra
    const extraEl = document.createElement('span');
    extraEl.classList.add('letter', 'extra');
    extraEl.textContent = char;
    // Insertar antes del espacio al final
    const lastChild = wordEl.lastChild;
    wordEl.insertBefore(extraEl, lastChild);
    wordEl.classList.add('error');
    errorCount++;
    currentLetterIndex++;
  }
}

function handleSpace() {
  if (currentLetterIndex === 0) return; // no avanzar si la palabra está vacía

  const wordEl = getCurrentWordEl();
  const word = words[currentWordIndex];

  // Marcar letras no escritas como incorrectas
  for (let i = currentLetterIndex; i < word.length; i++) {
    wordEl.children[i].className = 'letter incorrect';
    errorCount++;
    totalTyped++;
  }

  // ¿Palabra correcta?
  const isWordCorrect = [...wordEl.querySelectorAll('.letter:not(.space)')].every(l => l.classList.contains('correct'));
  if (!isWordCorrect) wordEl.classList.add('error');
  else { correctChars++; completedWords++; } // bonus de espacio correcto

  currentWordIndex++;
  currentLetterIndex = 0;

  // Generar más palabras si es necesario
  if (currentWordIndex >= words.length - 20) {
    const moreWords = generateWords(50);
    moreWords.forEach(w => {
      words.push(w);
      const display = document.getElementById('words-display');
      const wordEl2 = document.createElement('span');
      wordEl2.classList.add('word');
      wordEl2.dataset.index = words.length - 1;
      w.split('').forEach((char, li) => {
        const lEl = document.createElement('span');
        lEl.classList.add('letter');
        lEl.dataset.word = words.length - 1;
        lEl.dataset.letter = li;
        lEl.textContent = char;
        wordEl2.appendChild(lEl);
      });
      const sp = document.createElement('span');
      sp.classList.add('letter', 'space');
      sp.innerHTML = '&nbsp;';
      wordEl2.appendChild(sp);
      display.appendChild(wordEl2);
    });
  }
}

function handleBackspace() {
  if (currentLetterIndex > 0) {
    currentLetterIndex--;
    const wordElement = getCurrentWordEl();
    const letterElement = wordElement.children[currentLetterIndex];

    if (letterElement.classList.contains('extra')) {
      letterElement.remove();
      wordElement.classList.remove('error');
    } else {
      letterElement.className = 'letter';
    }
    if (currentLetterIndex === 0) wordElement.classList.remove('error');
  } else if (currentWordIndex > 0) {
    currentWordIndex--;
    const wordElement = getCurrentWordEl();
    const word = words[currentWordIndex];
    const extraElements = wordElement.querySelectorAll('.extra');
    extraElements.forEach(element => element.remove());
    currentLetterIndex = word.length;
    [...wordElement.children].forEach((element, index) => {
      if (index <= word.length) element.className = 'letter';
    });
    wordElement.classList.remove('error');
  }
}

function finishGame() {
  stopTimer();
  gameActive = false;
  gameFinished = true;

  const elapsed = selectedTime;
  const elapsedMin = elapsed / 60;
  const wpm = elapsedMin > 0 ? Math.round(correctChars / 5 / elapsedMin) : 0;
  const acc = totalTyped > 0 ? Math.round((correctChars / totalTyped) * 100) : 100;

  document.getElementById('result-wpm').textContent = wpm;
  document.getElementById('result-acc').textContent = `${acc}%`;
  document.getElementById('result-words').textContent = completedWords;
  document.getElementById('result-errors').textContent = errorCount;

  document.getElementById('typing-container').style.display = 'none';
  document.getElementById('results-panel').classList.remove('hidden');

  // Guardar resultado en backend
  saveResult({ wpm, accuracy: acc, time: elapsed, words: completedWords, errors: errorCount });
}

function restartGame() {
  initGame();
}

function resetGame() {
  stopTimer();
  initGame();
}

// =============================================
// API REQUESTS
// =============================================
async function saveResult(result) {
  if (!token) return;
  try {
    await fetch(`${API}/api/game/result`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`,
      },
      body: JSON.stringify(result),
    });
    showToast('¡Resultado guardado! 🎉', 'success');
  } catch (err) {
    console.error('Error guardando resultado:', err);
  }
}

async function fetchLeaderboard() {
  if (!token) return null;
  const res = await fetch(`${API}/api/game/leaderboard`, {
    headers: { 'Authorization': `Bearer ${token}` },
  });
  if (!res.ok) throw new Error('Error al obtener leaderboard');
  return res.json();
}

async function fetchMyStats() {
  if (!token) return null;
  const res = await fetch(`${API}/api/game/my-stats`, {
    headers: { 'Authorization': `Bearer ${token}` },
  });
  if (!res.ok) throw new Error('Error al obtener estadísticas');
  return res.json();
}

// =============================================
// LEADERBOARD MODAL
// =============================================
let currentLeaderboardTab = 'global';
let cachedLeaderboard = null;

async function showLeaderboard() {
  document.getElementById('modal-overlay').classList.remove('hidden');
  await loadLeaderboardTab('global');
}

function closeModal() {
  document.getElementById('modal-overlay').classList.add('hidden');
}

async function switchLeaderboardTab(tab) {
  document.querySelectorAll('.modal-tab').forEach((btn, i) => {
    btn.classList.toggle('active', ['global','me','stats'][i] === tab);
  });
  currentLeaderboardTab = tab;
  await loadLeaderboardTab(tab);
}

async function loadLeaderboardTab(tab) {
  const body = document.getElementById('modal-body');
  body.innerHTML = '<div class="loading-spinner">Cargando...</div>';

  try {
    if (tab === 'global' || tab === 'me') {
      if (!cachedLeaderboard) {
        cachedLeaderboard = await fetchLeaderboard();
      }
      if (tab === 'global') renderGlobalLeaderboard(cachedLeaderboard.topResults);
      else renderMyResults(cachedLeaderboard.myResults);
    } else {
      const stats = await fetchMyStats();
      renderMyStats(stats);
    }
  } catch (err) {
    body.innerHTML = `<div class="no-data">Error cargando datos. Intenta de nuevo.</div>`;
  }
}

function renderGlobalLeaderboard(data) {
  const body = document.getElementById('modal-body');
  if (!data || data.length === 0) {
    body.innerHTML = '<div class="no-data">Aún no hay resultados. ¡Sé el primero!</div>';
    return;
  }

  const rankIcons = ['🥇', '🥈', '🥉'];
  const rankClasses = ['gold', 'silver', 'bronze'];

  let html = `
    <table class="lb-table">
      <thead>
        <tr>
          <th>#</th>
          <th>Jugador</th>
          <th>WPM</th>
          <th>Precisión</th>
          <th>Palabras</th>
        </tr>
      </thead>
      <tbody>
  `;

  data.forEach((row, i) => {
    const rankClass = i < 3 ? rankClasses[i] : '';
    const rankIcon = i < 3 ? rankIcons[i] : `${i + 1}`;
    html += `
      <tr>
        <td class="lb-rank ${rankClass}">${rankIcon}</td>
        <td>${row.user?.name || 'Usuario'}</td>
        <td class="lb-wpm">${row.wpm}</td>
        <td>${row.accuracy}%</td>
        <td>${row.words}</td>
      </tr>
    `;
  });

  html += '</tbody></table>';
  body.innerHTML = html;
}

function renderMyResults(data) {
  const body = document.getElementById('modal-body');
  if (!data || data.length === 0) {
    body.innerHTML = '<div class="no-data">Aún no tienes resultados. ¡Juega primero!</div>';
    return;
  }

  let html = `
    <table class="lb-table">
      <thead>
        <tr>
          <th>#</th>
          <th>WPM</th>
          <th>Precisión</th>
          <th>Palabras</th>
          <th>Errores</th>
        </tr>
      </thead>
      <tbody>
  `;

  data.forEach((row, i) => {
    html += `
      <tr>
        <td class="lb-rank">${i + 1}</td>
        <td class="lb-wpm">${row.wpm}</td>
        <td>${row.accuracy}%</td>
        <td>${row.words}</td>
        <td style="color: var(--text-error)">${row.errors || 0}</td>
      </tr>
    `;
  });

  html += '</tbody></table>';
  body.innerHTML = html;
}

function renderMyStats(stats) {
  const body = document.getElementById('modal-body');
  body.innerHTML = `
    <div class="stats-grid">
      <div class="stats-card">
        <span class="stats-card-label">Partidas jugadas</span>
        <span class="stats-card-value">${stats.totalGames}</span>
      </div>
      <div class="stats-card">
        <span class="stats-card-label">Mejor WPM</span>
        <span class="stats-card-value">${stats.bestWpm}</span>
      </div>
      <div class="stats-card">
        <span class="stats-card-label">WPM promedio</span>
        <span class="stats-card-value">${stats.avgWpm}</span>
      </div>
      <div class="stats-card">
        <span class="stats-card-label">Precisión media</span>
        <span class="stats-card-value">${stats.avgAccuracy}%</span>
      </div>
    </div>
  `;
}

// =============================================
// TOAST
// =============================================
let toastTimer = null;
function showToast(msg, type = '') {
  const toast = document.getElementById('toast');
  toast.textContent = msg;
  toast.className = `toast show ${type}`;
  if (toastTimer) clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    toast.classList.remove('show');
  }, 3000);
}

// =============================================
// SESSION CHECK & INIT
// =============================================
async function checkSession() {
  if (!token) return false;
  try {
    const res = await fetch(`${API}/api/auth/`, {
      headers: { 'Authorization': `Bearer ${token}` },
    });
    if (!res.ok) { token = ''; localStorage.removeItem('mt_token'); return false; }
    const data = await res.json();
    currentUser = data.user;
    return true;
  } catch {
    return false;
  }
}

document.addEventListener('DOMContentLoaded', async () => {
  initParticles();

  // Verificar sesión activa
  const hasSession = await checkSession();
  if (hasSession) {
    goToGame();
  }

  // Listener del teclado (juego)
  document.addEventListener('keydown', (e) => {
    if (document.getElementById('game-page').classList.contains('active')) {
      // No capturar si el modal está abierto
      if (!document.getElementById('modal-overlay').classList.contains('hidden')) return;
      handleKeydown(e);
    }
  });

  // Clic en el área de typing
  document.getElementById('typing-container').addEventListener('click', () => {
    document.getElementById('typing-container').focus();
  });

  // Cerrar modal con Escape
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') closeModal();
  });
});
