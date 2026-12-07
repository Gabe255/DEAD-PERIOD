// Phones and tablets (iPads too, which say they're a Mac) report a pixel ratio of 2-3: the game would draw 9 pixels for every point on screen.
// On a small screen 1.5 looks just as sharp and is about 4x less work per frame.
(function () {
  var touch = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /Mac/.test(navigator.userAgent));
  if (!touch) return;
  var real = window.devicePixelRatio || 1;
  try {
    // and on a big tablet, keep the drawing buffer about 1600 pixels across at most
    var cap = Math.min(real, 1.5, 1600 / Math.max(screen.width, screen.height, 1));
    cap = Math.max(cap, 1);
    Object.defineProperty(window, "devicePixelRatio", { get: function () { return cap; }, configurable: true });
  } catch (e) {}
})();
