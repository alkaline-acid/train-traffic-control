const game = document.getElementById("game");
const gameStatus = document.getElementById("status");
const loadButton = document.getElementById("load-save");
const chooseButton = document.getElementById("choose-level");
const levelMenu = document.getElementById("level-menu");
const stage = document.getElementById("stage");
const loader = document.getElementById("loader");
const homeControls = document.getElementById("home-controls");
const languagePicker = document.getElementById("language-picker");
const fullScreen = document.getElementById("fullscreen");
const fullScreenPlay = document.getElementById("fullscreen-play");
const labels = {
  zh: {
    title: "铁路交通调度", loading: "正在加载…", load: "读取存档", levels: "关卡选择",
    language: "语言", close: "关闭", fullscreen: "全屏", exitFullscreen: "退出全屏", startup: "请双击 Start-Game.cmd 启动游戏。",
    failed: "游戏加载失败，请重新启动。", saveOK: "已存档", saveFailed: "存档失败",
    restoring: "正在恢复关卡…", restored: "读档完成，点击「继续」开始调度。",
    noSave: "还没有存档", unreadable: "无法读取存档", badRestore: "无法恢复这个存档。",
    oldYard: "三站联运暂未开放，原存档已保留。",
    timeout: "读档超时，可重新尝试。", entering: "正在进入关卡…", home: "正在返回首页…",
    noFullscreen: "浏览器当前无法进入全屏。",
    names: ["第一关 · 英国", "第二关 · 中国", "第三关 · 美国", "第四关 · 印度", "第五关 · 南美"],
  },
  en: {
    title: "Train Traffic Control", loading: "Loading…", load: "Load save", levels: "Select level",
    language: "Language", close: "Close", fullscreen: "Full screen", exitFullscreen: "Exit full screen", startup: "Double-click Start-Game.cmd to launch.",
    failed: "The game could not load. Please restart it.", saveOK: "Game saved", saveFailed: "Could not save the game",
    restoring: "Restoring your game…", restored: "Save loaded. Select Resume to continue.",
    noSave: "No saved game yet", unreadable: "Could not read the save", badRestore: "This save could not be restored.",
    oldYard: "Three Stations is unavailable. Your save is still there.",
    timeout: "The save took too long to load. You can try again.", entering: "Loading level…", home: "Returning home…",
    noFullscreen: "Your browser could not enter full screen.",
    names: ["Level 1 · UK", "Level 2 · China", "Level 3 · USA", "Level 4 · India", "Level 5 · South America"],
  },
};
let language = new URLSearchParams(location.search).get("lang") === "en" ? "en" : "zh";
let screen = "loading";
let inLevel = false;
let switchingLevel = false;
let api;
let saving = Promise.resolve();
let loading = false;
let priorVolume = 1;
let restoreWatchdog;

const copy = key => labels[language][key];

function setText() {
  document.documentElement.lang = language === "zh" ? "zh-CN" : "en";
  document.title = copy("title");
  game.setAttribute("aria-label", copy("title"));
  homeControls.setAttribute("aria-label", copy("levels"));
  loadButton.textContent = copy("load");
  chooseButton.textContent = copy("levels");
  document.getElementById("language-label").textContent = copy("language");
  for (const button of languagePicker.querySelectorAll("[data-language]")) {
    button.setAttribute("aria-pressed", String(button.dataset.language === language));
  }
  document.getElementById("level-title").textContent = copy("levels");
  document.getElementById("close-level-menu").textContent = copy("close");
  setFullscreenLabel();
  document.getElementById("loading-title").textContent = copy("title");
  document.getElementById("loading-label").textContent = copy("loading");
  for (const button of levelMenu.querySelectorAll("[data-level]")) {
    button.textContent = copy("names")[Number(button.dataset.level) - 1];
  }
}

function showScreen() {
  loader.hidden = !loading && screen !== "loading";
  homeControls.hidden = !loader.hidden || screen !== "home";
  fullScreenPlay.hidden = !loader.hidden || !inLevel;
  if (homeControls.hidden) languagePicker.open = false;
  stage.toggleAttribute("data-sidepanels", loader.hidden && !inLevel);
}

async function configureGame(record, level) {
  screen = "loading";
  inLevel = false;
  showScreen();
  const player = window.RufflePlayer.newest().createPlayer();
  game.replaceChildren(player);
  api = player.ruffle();
  await api.load({
    url: "train-traffic-control-" + language + ".swf",
    autoplay: "on",
    unmuteOverlay: "hidden",
    allowNetworking: "internal",
    openUrlMode: "deny",
    allowScriptAccess: false,
    scale: "showAll",
    forceScale: true,
    letterbox: "on",
    preferredRenderer: "webgl",
    backgroundExecutionMode: "none",
    backgroundColor: "#151c20",
    parameters: record ? {railRestore: record} : level ? {railLevel: String(level)} : {},
  });
  api.traceObserver = handleGameTrace;
}

async function startGame() {
  setText();
  if (location.protocol === "file:") {
    gameStatus.textContent = copy("startup");
    return;
  }
  await configureGame();
  loadButton.disabled = false;
  chooseButton.disabled = false;
  gameStatus.textContent = copy("title");
}

function handleGameTrace(message) {
  window.railPlaybackClock.observeTrace(message);
  if (message.startsWith("rail-save:") && !loading) {
    saving = saving.then(async () => {
      const response = await fetch("/rail-save", {
        method: "POST", headers: {"X-Rail-Save": "1"}, body: message.slice(10),
      });
      gameStatus.textContent = response.ok ? copy("saveOK") : copy("saveFailed");
    }).catch(() => {
      gameStatus.textContent = copy("saveFailed");
    });
  } else if (message === "rail-load") {
    void loadSave();
  } else if (message === "rail-select") {
    queueMicrotask(openLevelMenu);
  } else if (message === "rail-home") {
    queueMicrotask(() => void changeGame());
  } else if (message.startsWith("rail-screen:")) {
    screen = message.slice(12);
    showScreen();
  } else if (message === "rail-controls:level" || message === "rail-controls:menu") {
    inLevel = message === "rail-controls:level";
    showScreen();
  } else if (message.startsWith("rail-toolbar:")) {
    stage.dataset.toolbar = message.slice("rail-toolbar:".length);
  } else if (message === "rail-restore:running" && loading) {
    watchRestore();
  } else if (message === "rail-restore:ready" && loading) {
    api.volume = priorVolume;
    finishLoading();
    gameStatus.textContent = copy("restored");
  } else if (message === "rail-restore:failed" && loading) {
    api.volume = priorVolume;
    finishLoading();
    gameStatus.textContent = copy("badRestore");
  }
}

function openLevelMenu() {
  if (loading || switchingLevel || !api || levelMenu.open) return;
  api.suspend();
  levelMenu.showModal();
}

levelMenu.addEventListener("close", () => {
  if (!switchingLevel) api.resume();
});

async function changeGame(level) {
  if (switchingLevel || loading) return;
  switchingLevel = true;
  if (levelMenu.open) levelMenu.close();
  window.railPlaybackClock.observeTrace("rail-playback-rate:1");
  gameStatus.textContent = copy(level ? "entering" : "home");
  try {
    await configureGame(null, level);
    gameStatus.textContent = copy("title");
  } catch (error) {
    screen = "ready";
    showScreen();
    gameStatus.textContent = copy("failed");
    console.error(error);
  } finally {
    switchingLevel = false;
  }
}

levelMenu.addEventListener("click", (event) => {
  const level = event.target.dataset.level;
  if (level) void changeGame(level);
});
languagePicker.addEventListener("click", (event) => {
  const selected = event.target.dataset.language;
  if (!selected) return;
  languagePicker.open = false;
  if (selected === language) return;
  language = selected;
  const url = new URL(location.href);
  url.searchParams.set("lang", language);
  history.replaceState(null, "", url);
  setText();
  void changeGame();
});

function finishLoading() {
  clearTimeout(restoreWatchdog);
  loading = false;
  game.inert = false;
  loadButton.disabled = false;
  showScreen();
}

function watchRestore() {
  clearTimeout(restoreWatchdog);
  restoreWatchdog = setTimeout(() => {
    window.railPlaybackClock.observeTrace("rail-playback-rate:1");
    api.volume = priorVolume;
    finishLoading();
    if (screen === "loading") { screen = "ready"; showScreen(); }
    gameStatus.textContent = copy("timeout");
  }, 35000);
}

async function loadSave() {
  if (loading || !api) return;
  loading = true;
  loadButton.disabled = true;
  await saving;
  try {
    const response = await fetch("/rail-save", {cache: "no-store"});
    if (!response.ok) {
      gameStatus.textContent = copy(response.status === 404 ? "noSave" : "unreadable");
      finishLoading();
      return;
    }
    const record = await response.text();
    if (record.split("|", 2)[1] === "6") {
      gameStatus.textContent = copy("oldYard");
      finishLoading();
      return;
    }
    gameStatus.textContent = copy("restoring");
    game.inert = true;
    priorVolume = api.volume;
    window.railPlaybackClock.observeTrace("rail-playback-rate:1");
    watchRestore();
    await configureGame(record);
    if (loading) api.volume = 0;
  } catch (error) {
    if (screen === "loading") screen = "ready";
    gameStatus.textContent = copy("badRestore");
    finishLoading();
    console.error(error);
  }
}

startGame().catch((error) => {
  gameStatus.textContent = copy("failed");
  console.error(error);
});

loadButton.addEventListener("click", () => void loadSave());
chooseButton.addEventListener("click", openLevelMenu);
function setFullscreenLabel() {
  const label = copy(document.fullscreenElement ? "exitFullscreen" : "fullscreen");
  fullScreen.textContent = fullScreenPlay.textContent = label;
}

async function toggleFullscreen() {
  try {
    if (document.fullscreenElement) await document.exitFullscreen();
    else await document.querySelector("main").requestFullscreen();
  } catch (error) {
    gameStatus.textContent = copy("noFullscreen");
    console.error(error);
  }
}

fullScreen.addEventListener("click", toggleFullscreen);
fullScreenPlay.addEventListener("click", toggleFullscreen);
document.addEventListener("fullscreenchange", setFullscreenLabel);
