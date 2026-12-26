const app = document.querySelector('#app');
const connection = document.querySelector('#connection');
const notice = document.querySelector('#notice');
let snapshot = null;
let choices = { left: null, right: null };
let busy = false;
let noticeTimer = null;
const gestures = ['rock', 'paper', 'scissors'];
const titleCase = text => text ? text[0].toUpperCase() + text.slice(1) : 'Choose';

function handCard(value, hand, className = '') {
  return '<div class="hand-card ' + className + '"><small>' + hand +
    ' hand</small><strong>' + (value ? titleCase(value) : '-') + '</strong></div>';
}
function pairMarkup(pair, side, result) {
  return ['left', 'right'].map((hand, i) => handCard(
    pair?.[i], hand,
    !pair ? 'hidden-hand' : result ? (result.withdrawn[side] === hand ? 'withdrawn' : 'survivor') : ''
  )).join('');
}
function menu() {
  return '<section class="menu"><div class="menu-copy">' +
    '<h1>MINUS<span>ONE</span></h1>' +
    '<p class="description">Two hands. One decision. Pick two gestures, then withdraw one. First to five wins.</p>' +
    '<div class="menu-actions"><button class="button primary" data-action="start">Single player</button>' +
    '<button class="button secondary" disabled>Multiplayer � planned</button></div></div>' +
    '<div class="menu-art" aria-hidden="true"><div class="preview-pairs">' +
    '<div><p class="preview-label">Opponent</p><div class="card-row">' + pairMarkup(null, 1, null) + '</div></div>' +
    '<div><p class="preview-label">You</p><div class="card-row">' +
    handCard('rock', 'left') + handCard('paper', 'right') + '</div></div></div></div></section>';
}

function selectionControls() {
  return '<div class="controls"><div class="selector-grid">' +
    ['left', 'right'].map(hand => '<section class="selector"><h3>' + titleCase(hand) +
      ' hand</h3><div class="gesture-options">' + gestures.map(gesture =>
        '<button class="gesture" data-pick="' + gesture + '" data-hand="' + hand +
        '" aria-pressed="false">' + titleCase(gesture) + '</button>').join('') +
      '</div></section>').join('') +
    '</div><button class="button primary" id="lock" data-action="select" disabled>Lock gestures</button></div>';
}
function withdrawalControls(state) {
  return '<div class="controls"><div class="withdraw-options">' +
    ['left', 'right'].map((hand, i) =>
      '<button class="button" data-action="withdraw" data-hand="' + hand + '">Withdraw ' +
      titleCase(hand) + ' � ' + titleCase(state.pairs[0][i]) + '</button>').join('') + '</div></div>';
}
function resultControls(state) {
  const outcome = state.result.outcome;
  const complete = state.phase === 'complete';
  const title = complete ? (state.score.you === 5 ? 'Match won' : 'Match lost') :
    outcome === 'win' ? 'Round won' : outcome === 'loss' ? 'Round lost' : 'Draw';
  const style = complete ? (state.score.you === 5 ? 'win' : 'loss') : outcome;
  const detail = complete ? state.roundsPlayed + ' rounds � ' + state.draws + ' draws' :
    titleCase(state.result.remaining[0]) + ' vs ' + titleCase(state.result.remaining[1]) +
      (outcome === 'draw' ? ' � No points awarded' : '');
  return '<div class="result"><h2 class="' + style + '">' + title + '</h2><p>' + detail +
    '</p><div class="result-actions">' +
    (complete ? '<button class="button primary" data-action="start">Play again</button>' +
      '<button class="button secondary" data-action="menu">Main menu</button>' :
      '<button class="button primary" data-action="next">Next round</button>') + '</div></div>';
}

function game(state) {
  const selecting = state.phase === 'selecting';
  const withdrawing = state.phase === 'withdrawing';
  const timed = selecting || withdrawing;
  const phaseTitle = selecting ? 'Choose both gestures' : withdrawing ? 'Withdraw one hand' : 'Round result';
  const detail = selecting ? 'The opponent's choices remain hidden until you lock yours.' :
    withdrawing ? 'Both pairs are revealed. Choose which hand to discard.' : '';
  const ownPair = selecting ? [choices.left, choices.right] : state.pairs?.[0];
  return '<section class="game"><div class="scorebar">' +
    '<div class="score-side"><span>You</span><b class="score-value">' + state.score.you + '</b></div>' +
    '<div class="round-info"><b>Round ' + state.round + '</b>First to 5</div>' +
    '<div class="score-side opponent"><b class="score-value">' + state.score.opponent + '</b><span>Opponent</span></div></div>' +
    (timed ? '<div class="stage"><h2>' + phaseTitle + '</h2><p>' + detail +
      '</p><div class="timer"><progress id="time-bar" max="100" value="100" aria-label="Time remaining"></progress>' +
      '<strong id="time-text">-</strong></div></div>' : '') +
    '<div class="table"><div class="player-area"><p class="player-label">Opponent</p><div class="card-row">' +
    pairMarkup(state.pairs?.[1], 1, state.result) + '</div></div><div class="table-divider"></div>' +
    '<div class="player-area"><p class="player-label">You</p><div class="card-row" id="own-pair">' +
    pairMarkup(ownPair, 0, state.result) + '</div></div></div>' +
    (selecting ? selectionControls() : withdrawing ? withdrawalControls(state) : resultControls(state)) + '</section>';
}

function updateSelection() {
  document.querySelectorAll('[data-pick]').forEach(button => {
    button.setAttribute('aria-pressed', String(choices[button.dataset.hand] === button.dataset.pick));
    button.disabled = busy;
  });
  const own = document.querySelector('#own-pair');
  if (own) own.innerHTML = pairMarkup([choices.left, choices.right], 0, null);
  const lock = document.querySelector('#lock');
  if (lock) lock.disabled = busy || !choices.left || !choices.right;
}
function updateTimer() {
  const bar = document.querySelector('#time-bar');
  const text = document.querySelector('#time-text');
  if (!bar || snapshot?.remainingMs == null) return;
  bar.value = 100 * snapshot.remainingMs / snapshot.phaseDurationMs;
  text.textContent = Math.ceil(snapshot.remainingMs / 1000) + 's';
}
function setBusy(value) {
  busy = value;
  document.querySelectorAll('[data-action]').forEach(button => { button.disabled = value; });
  if (snapshot?.state?.phase === 'selecting') updateSelection();
}
function accept(next) {
  if (snapshot && next.revision < snapshot.revision) return;
  const changed = !snapshot || next.revision !== snapshot.revision;
  if (!changed && snapshot.remainingMs != null && next.remainingMs != null) {
    next.remainingMs = Math.min(next.remainingMs, snapshot.remainingMs);
  }
  snapshot = next;
  connection.textContent = 'Engine connected';
  connection.className = 'connection online';
  if (changed) {
    choices = { left: null, right: null };
    app.innerHTML = next.state ? game(next.state) : menu();
    setBusy(busy);
  }
  updateTimer();
}
function showNotice(message) {
  clearTimeout(noticeTimer);
  notice.textContent = message;
  notice.hidden = false;
  noticeTimer = setTimeout(() => { notice.hidden = true; }, 3500);
}
async function request(path, data) {
  const response = await fetch(path, data === undefined ? {} : {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data)
  });
  const result = await response.json();
  if (!response.ok) throw new Error(result.error || 'Request failed');
  return result;
}
async function poll() {
  try { accept(await request('/api/state')); }
  catch {
    connection.textContent = 'Engine disconnected';
    connection.className = 'connection offline';
  }
  setTimeout(poll, 250);
}

app.addEventListener('click', async event => {
  const button = event.target.closest('button');
  if (!button || busy || button.disabled) return;
  if (button.dataset.pick) {
    choices[button.dataset.hand] = button.dataset.pick;
    updateSelection();
    return;
  }

  const action = button.dataset.action;
  if (!action || !snapshot) return;
  setBusy(true);
  try {
    const body = { revision: snapshot.revision, action };
    if (action === 'select') Object.assign(body, choices);
    if (action === 'withdraw') body.hand = button.dataset.hand;
    accept(await request(action === 'start' ? '/api/start' : '/api/action', body));
  } catch (error) {
    showNotice(error.message);
    try { accept(await request('/api/state')); } catch {}
  } finally {
    setBusy(false);
  }
});

poll();
