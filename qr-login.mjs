import { renderSVG } from "uqr";

const MODAL_ID = "tg-qr-login-modal";
const STYLE_ID = "tg-qr-login-style";

let activeCleanup = null;

function ensureStyles() {
  if (document.getElementById(STYLE_ID)) return;
  const style = document.createElement("style");
  style.id = STYLE_ID;
  style.textContent = `
    .tg-qr-backdrop {
      position: fixed;
      inset: 0;
      z-index: 1000;
      background: rgba(18, 34, 23, 0.52);
      backdrop-filter: blur(4px);
      -webkit-backdrop-filter: blur(4px);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .tg-qr-dialog {
      width: 100%;
      max-width: 340px;
      background: var(--tg-surface, #ffffff);
      color: var(--tg-text, #18261c);
      border: 1px solid var(--tg-border, rgba(24, 64, 38, 0.12));
      border-radius: var(--radius-lg, 14px);
      box-shadow: 0 12px 36px rgba(18, 52, 28, 0.2);
      padding: 18px;
      display: flex;
      flex-direction: column;
      gap: 12px;
      font-family: inherit;
    }
    .tg-qr-header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 8px;
    }
    .tg-qr-title {
      font-size: 16px;
      font-weight: 700;
      margin: 0;
    }
    .tg-qr-sub {
      font-size: 12.5px;
      color: var(--tg-text-secondary, #526859);
      margin: 0;
      line-height: 1.5;
    }
    .tg-qr-box {
      width: 224px;
      height: 224px;
      margin: 2px auto;
      padding: 10px;
      border-radius: var(--radius-md, 10px);
      border: 1px solid var(--tg-border, rgba(24, 64, 38, 0.1));
      background: #ffffff;
      display: flex;
      align-items: center;
      justify-content: center;
      transition: opacity 0.2s ease;
    }
    .tg-qr-box.tg-qr-expired {
      opacity: 0.28;
    }
    .tg-qr-box svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .tg-qr-video-wrap {
      width: 100%;
      aspect-ratio: 1 / 1;
      max-height: 280px;
      border-radius: var(--radius-md, 10px);
      overflow: hidden;
      background: #0f1a12;
      position: relative;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .tg-qr-video-wrap video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
    .tg-qr-frame {
      position: absolute;
      width: 66%;
      height: 66%;
      border: 2px solid rgba(66, 200, 100, 0.9);
      border-radius: 12px;
      box-shadow: 0 0 0 9999px rgba(0, 0, 0, 0.28);
      pointer-events: none;
    }
    .tg-qr-status {
      font-size: 12.5px;
      color: var(--tg-text-secondary, #526859);
      text-align: center;
      line-height: 1.5;
      min-height: 19px;
    }
    .tg-qr-status.tg-qr-err {
      color: var(--tg-danger, #c63636);
    }
    .tg-qr-status.tg-qr-ok {
      color: var(--tg-primary-ink, #145727);
    }
    .tg-qr-fallback {
      padding: 12px;
      border-radius: var(--radius-md, 10px);
      background: var(--tg-canvas, #f4f8f5);
      border: 1px solid var(--tg-border, rgba(24, 64, 38, 0.1));
      font-size: 13px;
      color: var(--tg-text-secondary, #526859);
      line-height: 1.6;
    }
    .tg-qr-actions {
      display: flex;
      align-items: center;
      justify-content: flex-end;
      gap: 8px;
      margin-top: 2px;
    }
  `;
  document.head.appendChild(style);
}

function closeActiveModal() {
  if (typeof activeCleanup === "function") {
    const fn = activeCleanup;
    activeCleanup = null;
    fn();
  }
  const existing = document.getElementById(MODAL_ID);
  if (existing) existing.remove();
}

function createModal(titleText, subtitleText, onClose) {
  closeActiveModal();
  ensureStyles();

  const backdrop = document.createElement("div");
  backdrop.id = MODAL_ID;
  backdrop.className = "tg-qr-backdrop";
  backdrop.setAttribute("role", "dialog");
  backdrop.setAttribute("aria-modal", "true");

  const dialog = document.createElement("div");
  dialog.className = "tg-qr-dialog";

  const header = document.createElement("div");
  header.className = "tg-qr-header";

  const title = document.createElement("h3");
  title.className = "tg-qr-title";
  title.textContent = titleText;

  const closeX = document.createElement("button");
  closeX.type = "button";
  closeX.className = "ghost-btn";
  closeX.textContent = "关闭";

  header.append(title, closeX);
  dialog.appendChild(header);

  if (subtitleText) {
    const sub = document.createElement("p");
    sub.className = "tg-qr-sub";
    sub.textContent = subtitleText;
    dialog.appendChild(sub);
  }

  backdrop.appendChild(dialog);
  document.body.appendChild(backdrop);

  let closed = false;
  const doClose = () => {
    if (closed) return;
    closed = true;
    window.removeEventListener("keydown", onKeyDown);
    if (typeof onClose === "function") onClose();
    backdrop.remove();
    if (activeCleanup === doClose) {
      activeCleanup = null;
    }
  };

  const onKeyDown = (ev) => {
    if (ev.key === "Escape") doClose();
  };

  backdrop.addEventListener("click", (ev) => {
    if (ev.target === backdrop) doClose();
  });
  closeX.addEventListener("click", doClose);
  window.addEventListener("keydown", onKeyDown);
  activeCleanup = doClose;

  return {
    dialog,
    close: doClose,
    isClosed: () => closed,
  };
}

function extractQrToken(rawValue) {
  if (typeof rawValue !== "string") return null;
  const trimmed = rawValue.trim();
  if (!trimmed) return null;
  try {
    const parsed = new URL(trimmed, window.location.origin);
    const param = parsed.searchParams.get("qr_login");
    if (param && param.trim()) return param.trim();
  } catch {
    // Fall through to raw token check.
  }
  if (/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(trimmed)) {
    return trimmed;
  }
  return null;
}

async function exchangeQrToken(token) {
  const resp = await fetch("/api/auth/qr-exchange", {
    method: "POST",
    credentials: "same-origin",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ token }),
  });
  let data = null;
  try {
    data = await resp.json();
  } catch {
    data = null;
  }
  if (!resp.ok || !data || data.ok !== true) {
    const msg =
      (data && (data.error || data.message)) ||
      `登录失败 (HTTP ${resp.status})`;
    return { ok: false, error: msg };
  }
  return { ok: true, data };
}

export async function consumeQrLoginFromUrl() {
  try {
    const url = new URL(window.location.href);
    const token = url.searchParams.get("qr_login");
    if (!token) return;

    url.searchParams.delete("qr_login");
    const nextUrl = `${url.pathname}${url.search}${url.hash}`;
    window.history.replaceState(null, "", nextUrl || "/");

    const trimmed = token.trim();
    if (!trimmed) return;

    const result = await exchangeQrToken(trimmed);
    if (!result.ok) {
      console.warn("[qr-login] exchange failed:", result.error);
    }
  } catch (err) {
    console.warn("[qr-login] consumeQrLoginFromUrl error:", err);
  }
}

async function showQrLoginModal() {
  let timerId = null;
  const clearTimer = () => {
    if (timerId !== null) {
      window.clearInterval(timerId);
      timerId = null;
    }
  };

  const modal = createModal(
    "手机扫码登录",
    "使用手机端「扫码登录」或系统相机扫描下方二维码，即可同步登录当前账号。",
    clearTimer
  );

  const qrBox = document.createElement("div");
  qrBox.className = "tg-qr-box";
  qrBox.textContent = "正在生成二维码...";

  const status = document.createElement("div");
  status.className = "tg-qr-status";
  status.textContent = "正在获取临时凭证...";

  const actions = document.createElement("div");
  actions.className = "tg-qr-actions";

  const refreshBtn = document.createElement("button");
  refreshBtn.type = "button";
  refreshBtn.className = "btn btn-sm";
  refreshBtn.textContent = "刷新二维码";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn btn-primary btn-sm";
  closeBtn.textContent = "完成";
  closeBtn.addEventListener("click", modal.close);

  actions.append(refreshBtn, closeBtn);
  modal.dialog.append(qrBox, status, actions);

  const loadToken = async () => {
    clearTimer();
    refreshBtn.disabled = true;
    qrBox.classList.remove("tg-qr-expired");
    qrBox.textContent = "正在生成二维码...";
    status.className = "tg-qr-status";
    status.textContent = "正在获取临时凭证...";

    try {
      const resp = await fetch("/api/auth/qr-token", {
        method: "POST",
        credentials: "same-origin",
        headers: { "content-type": "application/json" },
      });
      let data = null;
      try {
        data = await resp.json();
      } catch {
        data = null;
      }
      if (modal.isClosed()) return;
      if (!resp.ok || !data || !data.token) {
        const msg =
          (data && (data.error || data.message)) ||
          `生成失败 (HTTP ${resp.status})`;
        qrBox.textContent = "生成失败";
        status.className = "tg-qr-status tg-qr-err";
        status.textContent = msg;
        refreshBtn.disabled = false;
        return;
      }

      const qrUrl = `${window.location.origin}/?qr_login=${encodeURIComponent(data.token)}`;
      qrBox.innerHTML = renderSVG(qrUrl, { ecc: "M", border: 2 });

      let remaining =
        typeof data.expires_in_sec === "number" && data.expires_in_sec > 0
          ? Math.floor(data.expires_in_sec)
          : 120;

      const updateCountdown = () => {
        if (remaining > 0) {
          status.className = "tg-qr-status";
          status.textContent = `有效时间 ${remaining} 秒`;
        } else {
          clearTimer();
          qrBox.classList.add("tg-qr-expired");
          status.className = "tg-qr-status tg-qr-err";
          status.textContent = "二维码已过期，请点击刷新";
        }
      };

      updateCountdown();
      timerId = window.setInterval(() => {
        if (modal.isClosed()) {
          clearTimer();
          return;
        }
        remaining -= 1;
        updateCountdown();
      }, 1000);
    } catch (err) {
      if (modal.isClosed()) return;
      qrBox.textContent = "网络异常";
      status.className = "tg-qr-status tg-qr-err";
      status.textContent = `网络错误：${err && err.message ? err.message : String(err)}`;
    } finally {
      if (!modal.isClosed()) {
        refreshBtn.disabled = false;
      }
    }
  };

  refreshBtn.addEventListener("click", () => {
    void loadToken();
  });

  await loadToken();
}

async function scanQrLoginModal() {
  let mediaStream = null;
  let scanTimer = null;
  let scanning = false;

  const stopCamera = () => {
    scanning = false;
    if (scanTimer !== null) {
      window.clearTimeout(scanTimer);
      scanTimer = null;
    }
    if (mediaStream) {
      for (const track of mediaStream.getTracks()) {
        try {
          track.stop();
        } catch {
          // Ignore track stop errors.
        }
      }
      mediaStream = null;
    }
  };

  const modal = createModal(
    "扫码登录",
    "对准桌面端「账号 -> 手机扫码登录」中的二维码即可快速登录。",
    stopCamera
  );

  const hasBarcodeDetector = typeof window.BarcodeDetector === "function";
  const hasGetUserMedia =
    Boolean(navigator.mediaDevices) &&
    typeof navigator.mediaDevices.getUserMedia === "function";

  if (!hasBarcodeDetector || !hasGetUserMedia) {
    const fallback = document.createElement("div");
    fallback.className = "tg-qr-fallback";
    fallback.textContent =
      "当前浏览器不支持网页内扫码（需要支持原生 BarcodeDetector 的浏览器，如 Android Chrome）。请直接使用手机系统相机或扫一扫识别桌面端二维码，打开链接即可自动完成登录。";

    const actions = document.createElement("div");
    actions.className = "tg-qr-actions";
    const closeBtn = document.createElement("button");
    closeBtn.type = "button";
    closeBtn.className = "btn btn-primary btn-sm";
    closeBtn.textContent = "知道了";
    closeBtn.addEventListener("click", modal.close);
    actions.appendChild(closeBtn);

    modal.dialog.append(fallback, actions);
    return;
  }

  const videoWrap = document.createElement("div");
  videoWrap.className = "tg-qr-video-wrap";

  const video = document.createElement("video");
  video.setAttribute("playsinline", "true");
  video.muted = true;
  video.autoplay = true;

  const frame = document.createElement("div");
  frame.className = "tg-qr-frame";

  videoWrap.append(video, frame);

  const status = document.createElement("div");
  status.className = "tg-qr-status";
  status.textContent = "正在启动后置摄像头...";

  const actions = document.createElement("div");
  actions.className = "tg-qr-actions";

  const retryBtn = document.createElement("button");
  retryBtn.type = "button";
  retryBtn.className = "btn btn-sm";
  retryBtn.textContent = "重新扫码";
  retryBtn.style.display = "none";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn btn-sm";
  closeBtn.textContent = "取消";
  closeBtn.addEventListener("click", modal.close);

  actions.append(retryBtn, closeBtn);
  modal.dialog.append(videoWrap, status, actions);

  let detector;
  try {
    detector = new window.BarcodeDetector({ formats: ["qr_code"] });
  } catch {
    detector = new window.BarcodeDetector();
  }

  const startScan = async () => {
    stopCamera();
    retryBtn.style.display = "none";
    status.className = "tg-qr-status";
    status.textContent = "正在启动后置摄像头...";

    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: { ideal: "environment" } },
        audio: false,
      });
      if (modal.isClosed()) {
        for (const track of stream.getTracks()) track.stop();
        return;
      }
      mediaStream = stream;
      video.srcObject = stream;
      await video.play();
      if (modal.isClosed()) {
        stopCamera();
        return;
      }

      scanning = true;
      status.textContent = "请将二维码对准取景框";

      const tick = async () => {
        if (!scanning || modal.isClosed()) return;
        try {
          if (video.readyState >= 2) {
            const barcodes = await detector.detect(video);
            for (const code of barcodes) {
              const token = extractQrToken(code && code.rawValue);
              if (token) {
                stopCamera();
                status.className = "tg-qr-status";
                status.textContent = "已识别二维码，正在验证登录...";
                const res = await exchangeQrToken(token);
                if (modal.isClosed()) return;
                if (res.ok) {
                  status.className = "tg-qr-status tg-qr-ok";
                  status.textContent = "登录成功，正在进入...";
                  window.location.reload();
                  return;
                }
                status.className = "tg-qr-status tg-qr-err";
                status.textContent = `二维码无效或已过期：${res.error}`;
                retryBtn.style.display = "";
                return;
              }
            }
          }
        } catch {
          // Ignore transient frame detection errors while camera settles.
        }
        if (scanning && !modal.isClosed()) {
          scanTimer = window.setTimeout(tick, 180);
        }
      };

      scanTimer = window.setTimeout(tick, 180);
    } catch (err) {
      stopCamera();
      if (modal.isClosed()) return;
      status.className = "tg-qr-status tg-qr-err";
      status.textContent = `无法打开摄像头：${err && err.message ? err.message : String(err)}。也可以直接使用手机系统相机扫码打开链接登录。`;
      retryBtn.style.display = "";
    }
  };

  retryBtn.addEventListener("click", () => {
    void startScan();
  });

  await startScan();
}

export function installQrLoginHelpers() {
  window.__topixShowQrLogin = () => {
    void showQrLoginModal();
  };
  window.__topixScanQrLogin = () => {
    void scanQrLoginModal();
  };
}
