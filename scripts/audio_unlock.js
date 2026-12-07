// Phones (iPhone especially) keep web-game sound muted until a tap "unlocks" it, and the
// ring/silent switch mutes web audio unless the page asks for the media channel.
// This remembers every AudioContext the engine makes and wakes them all on each tap.
(function () {
  var ctxs = [];
  var Orig = window.AudioContext || window.webkitAudioContext;
  if (Orig) {
    var Wrapped = function (opts) {
      var c = opts ? new Orig(opts) : new Orig();
      ctxs.push(c);
      return c;
    };
    Wrapped.prototype = Orig.prototype;
    window.AudioContext = Wrapped;
    if (window.webkitAudioContext) window.webkitAudioContext = Wrapped;
  }
  // iOS 17+: play through the media channel (like music/videos), not the ringer channel
  try { if (navigator.audioSession) navigator.audioSession.type = "playback"; } catch (e) {}
  // older iOS: playing a silent <audio> element switches the page to the media channel too
  var silent = null;
  function silentWav() {
    var n = 4410, b = new ArrayBuffer(44 + n * 2), v = new DataView(b);
    function s(o, t) { for (var i = 0; i < t.length; i++) v.setUint8(o + i, t.charCodeAt(i)); }
    s(0, "RIFF"); v.setUint32(4, 36 + n * 2, true); s(8, "WAVE"); s(12, "fmt ");
    v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true);
    v.setUint32(24, 44100, true); v.setUint32(28, 88200, true); v.setUint16(32, 2, true);
    v.setUint16(34, 16, true); s(36, "data"); v.setUint32(40, n * 2, true);
    return URL.createObjectURL(new Blob([b], { type: "audio/wav" }));
  }
  function unlock() {
    try { if (navigator.audioSession) navigator.audioSession.type = "playback"; } catch (e) {}
    if (!silent) {
      try {
        silent = document.createElement("audio");
        silent.setAttribute("playsinline", "");
        silent.loop = true;
        silent.src = silentWav();
      } catch (e) {}
    }
    if (silent && silent.paused) { var p = silent.play(); if (p && p.catch) p.catch(function () {}); }
    for (var i = 0; i < ctxs.length; i++) {
      if (ctxs[i].state !== "running" && ctxs[i].state !== "closed") ctxs[i].resume();
    }
  }
  ["touchend", "pointerup", "mousedown", "keydown", "click"].forEach(function (ev) {
    window.addEventListener(ev, unlock, true);
  });
  // Leaving the game (typing a comment, voice dictation, another app): let go of the phone's audio
  // so the microphone works. Holding "playback" mode blocks dictation on iPhone ("mic has no sound").
  // The game keeps running; sound comes back on the next tap.
  function release() {
    try { if (navigator.audioSession) navigator.audioSession.type = "auto"; } catch (e) {}
    if (silent && !silent.paused) silent.pause();
    for (var i = 0; i < ctxs.length; i++) if (ctxs[i].state === "running") ctxs[i].suspend();
  }
  window.addEventListener("blur", release);
  window.addEventListener("pagehide", release);
  document.addEventListener("visibilitychange", function () {
    if (document.hidden) release();
    else for (var i = 0; i < ctxs.length; i++) if (ctxs[i].state === "suspended") ctxs[i].resume();
  });
})();
