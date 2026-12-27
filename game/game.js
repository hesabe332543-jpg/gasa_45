(() => {
  "use strict";

  const canvas = document.getElementById("game");
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const WORLD = { width: 2304, height: 1728 };
  const TILE = 48;
  const $ = (id) => document.getElementById(id);

  // The hero sheets use 64x64 cells. Row order is kept in one place for easy correction.
  const ROW_BY_DIRECTION = { down: 0, left: 1, right: 2, up: 3 };
  const imagePaths = {
    idle: "../extracted/hero/PNG/Swordsman_lvl1/Without_shadow/Swordsman_lvl1_Idle_without_shadow.png",
    run: "../extracted/hero/PNG/Swordsman_lvl1/Without_shadow/Swordsman_lvl1_Run_without_shadow.png",
    attack: "../extracted/hero/PNG/Swordsman_lvl1/Without_shadow/Swordsman_lvl1_attack_without_shadow.png",
    death: "../extracted/hero/PNG/Swordsman_lvl1/Without_shadow/Swordsman_lvl1_Death_without_shadow.png",
    rock1: "../extracted/rocks-pack/PNG/Objects_separately/Rock1_1.png",
    rock2: "../extracted/rocks-pack/PNG/Objects_separately/Rock2_1.png",
    rock3: "../extracted/rocks-pack/PNG/Objects_separately/Rock3_1.png",
    ruinBrown: "../extracted/ruins-pack/PNG/Assets/Brown_ruins1.png",
    ruinBlue: "../extracted/ruins-pack/PNG/Assets/Blue-gray_ruins1.png",
    ruinSand: "../extracted/ruins-pack/PNG/Assets/Sand_ruins2.png",
    citizen: "../game-assets/characters/people/Citizen1_Walk_without_shadow.png",
    exterior: "../game-assets/world/buildings/Exterior.png",
    flag: "../game-assets/world/props/Flags_animation.png"
  };

  const assets = {};
  let loadedAssets = 0;
  let failedAssets = 0;
  const assetNames = Object.keys(imagePaths);
  for (const [name, src] of Object.entries(imagePaths)) {
    const img = new Image();
    img.onload = () => { loadedAssets++; updateAssetStatus(); };
    img.onerror = () => { failedAssets++; updateAssetStatus(); };
    img.src = src;
    assets[name] = img;
  }

  function updateAssetStatus() {
    $("assetStatus").textContent = failedAssets
      ? `الرسوم: ${loadedAssets} جاهزة — ${failedAssets} تعذر تحميلها`
      : `الرسوم المحمّلة: ${loadedAssets} / ${assetNames.length}`;
  }

  const player = {
    x: 310, y: 820, radius: 15, speed: 205, hp: 5, maxHp: 5,
    facing: "down", moving: false, attackTimer: 0, attackHit: false,
    invulnerable: 0, coins: 0
  };

  const enemies = [
    { x: 760, y: 700, hp: 2, maxHp: 2, speed: 62, attackCooldown: 0.4, alive: true, phase: 0 },
    { x: 1130, y: 540, hp: 3, maxHp: 3, speed: 55, attackCooldown: 1.2, alive: true, phase: 1 },
    { x: 1710, y: 900, hp: 3, maxHp: 3, speed: 70, attackCooldown: 1.7, alive: true, phase: 2 }
  ];

  // Scenery is sorted by its ground position to keep the player in front/behind correctly.
  const scenery = [
    { kind: "rock1", x: 470, y: 700, w: 64, h: 64, solid: true },
    { kind: "rock2", x: 590, y: 540, w: 64, h: 64, solid: true },
    { kind: "rock3", x: 910, y: 970, w: 64, h: 64, solid: true },
    { kind: "rock1", x: 1040, y: 1030, w: 64, h: 64, solid: true },
    { kind: "rock2", x: 1360, y: 720, w: 64, h: 64, solid: true },
    { kind: "rock3", x: 1470, y: 680, w: 64, h: 64, solid: true },
    { kind: "rock1", x: 1870, y: 1160, w: 64, h: 64, solid: true },
    { kind: "ruinBrown", x: 1500, y: 440, w: 112, h: 112, solid: true },
    { kind: "ruinBlue", x: 1810, y: 570, w: 112, h: 128, solid: true },
    { kind: "ruinSand", x: 1950, y: 760, w: 80, h: 64, solid: true },
    { kind: "house", x: 240, y: 560, w: 170, h: 124, solid: true },
    { kind: "house", x: 420, y: 490, w: 170, h: 124, solid: true }
  ];

  const colliders = [
    { x: 0, y: 0, w: WORLD.width, h: 95, kind: "edge" },
    { x: 0, y: WORLD.height - 90, w: WORLD.width, h: 90, kind: "edge" },
    { x: 0, y: 0, w: 90, h: WORLD.height, kind: "edge" },
    { x: WORLD.width - 90, y: 0, w: 90, h: WORLD.height, kind: "edge" },
    { x: 1030, y: 150, w: 340, h: 210, kind: "water" }
  ];
  for (const item of scenery) {
    if (!item.solid) continue;
    colliders.push({
      x: item.x - item.w * 0.34,
      y: item.y - item.h * 0.48,
      w: item.w * 0.68,
      h: item.h * 0.42,
      kind: item.kind
    });
  }

  const npc = { x: 360, y: 470, frame: 0 };
  const input = { up: false, down: false, left: false, right: false };
  const camera = { x: 0, y: 0 };
  let started = false;
  let gameOver = false;
  let lastTime = 0;
  let elapsed = 0;
  let messageTimer = 5;
  let lastHud = 0;

  function intersectsCircleRect(cx, cy, radius, r) {
    const nx = Math.max(r.x, Math.min(cx, r.x + r.w));
    const ny = Math.max(r.y, Math.min(cy, r.y + r.h));
    const dx = cx - nx, dy = cy - ny;
    return dx * dx + dy * dy < radius * radius;
  }

  function canMove(x, y) {
    if (x < 110 || y < 110 || x > WORLD.width - 110 || y > WORLD.height - 110) return false;
    for (const r of colliders) {
      if (intersectsCircleRect(x, y, player.radius, r)) return false;
    }
    return true;
  }

  function setDirection(dir, value) {
    input[dir] = value;
    const button = document.querySelector(`[data-dir="${dir}"]`);
    if (button) button.classList.toggle("pressed", value);
  }

  document.querySelectorAll("[data-dir]").forEach((button) => {
    const dir = button.dataset.dir;
    button.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      button.setPointerCapture(e.pointerId);
      setDirection(dir, true);
    });
    const release = (e) => { e.preventDefault(); setDirection(dir, false); };
    button.addEventListener("pointerup", release);
    button.addEventListener("pointercancel", release);
    button.addEventListener("lostpointercapture", () => setDirection(dir, false));
  });

  const keyMap = {
    ArrowUp: "up", KeyW: "up", ArrowDown: "down", KeyS: "down",
    ArrowLeft: "left", KeyA: "left", ArrowRight: "right", KeyD: "right"
  };
  window.addEventListener("keydown", (e) => {
    if (keyMap[e.code]) { e.preventDefault(); setDirection(keyMap[e.code], true); }
    if (e.code === "Space" || e.code === "Enter") { e.preventDefault(); doAttack(); }
  });
  window.addEventListener("keyup", (e) => {
    if (keyMap[e.code]) { e.preventDefault(); setDirection(keyMap[e.code], false); }
  });
  window.addEventListener("blur", () => Object.keys(input).forEach(k => setDirection(k, false)));

  $("attackButton").addEventListener("pointerdown", (e) => { e.preventDefault(); doAttack(); });
  $("startButton").addEventListener("click", () => {
    started = true;
    $("overlay").classList.add("hidden");
  });

  function resetGame() {
    player.x = 310; player.y = 820; player.hp = player.maxHp; player.coins = 0;
    player.attackTimer = 0; player.invulnerable = 0;
    enemies.forEach((enemy, i) => {
      enemy.alive = true; enemy.hp = enemy.maxHp;
      enemy.x = [760, 1130, 1710][i]; enemy.y = [700, 540, 900][i];
      enemy.attackCooldown = 0.6 + i * 0.4;
    });
    gameOver = false; started = true;
    $("overlay").classList.add("hidden");
    $("hint").textContent = "تحرك نحو الأطلال وابحث عن البوابة الحجرية";
    updateHud();
  }

  function doAttack() {
    if (!started) return;
    if (gameOver) { resetGame(); return; }
    if (player.attackTimer > 0) return;
    player.attackTimer = 0.42;
    player.attackHit = false;
  }

  function updateHud() {
    $("healthText").textContent = `${player.hp} / ${player.maxHp}`;
    $("healthFill").style.width = `${Math.max(0, player.hp / player.maxHp) * 100}%`;
    $("coinText").textContent = String(player.coins);
  }

  function update(dt) {
    if (!started || gameOver) return;
    elapsed += dt;
    messageTimer = Math.max(0, messageTimer - dt);
    player.attackTimer = Math.max(0, player.attackTimer - dt);
    player.invulnerable = Math.max(0, player.invulnerable - dt);

    let dx = (input.right ? 1 : 0) - (input.left ? 1 : 0);
    let dy = (input.down ? 1 : 0) - (input.up ? 1 : 0);
    const length = Math.hypot(dx, dy);
    player.moving = length > 0;
    if (length > 0) {
      dx /= length; dy /= length;
      if (Math.abs(dx) > Math.abs(dy)) player.facing = dx > 0 ? "right" : "left";
      else player.facing = dy > 0 ? "down" : "up";
      const nx = player.x + dx * player.speed * dt;
      const ny = player.y + dy * player.speed * dt;
      if (canMove(nx, player.y)) player.x = nx;
      if (canMove(player.x, ny)) player.y = ny;
    }

    if (player.attackTimer > 0 && !player.attackHit) {
      const facing = {
        up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0]
      }[player.facing];
      for (const enemy of enemies) {
        if (!enemy.alive) continue;
        const ex = enemy.x - player.x, ey = enemy.y - player.y;
        const distance = Math.hypot(ex, ey);
        const dot = distance ? (ex * facing[0] + ey * facing[1]) / distance : 1;
        if (distance < 88 && dot > -0.2) {
          enemy.hp -= 1;
          enemy.phase = 3;
          if (enemy.hp <= 0) {
            enemy.alive = false;
            player.coins += 3;
            $("hint").textContent = "هزمت حارسًا! حصلت على 3 قطع ذهبية";
            messageTimer = 3;
          }
          player.attackHit = true;
        }
      }
    }

    for (const enemy of enemies) {
      if (!enemy.alive) continue;
      const ex = player.x - enemy.x, ey = player.y - enemy.y;
      const d = Math.hypot(ex, ey) || 1;
      enemy.attackCooldown -= dt;
      if (d < 330 && d > 34) {
        const mx = (ex / d) * enemy.speed * dt;
        const my = (ey / d) * enemy.speed * dt;
        const nx = enemy.x + mx, ny = enemy.y + my;
        if (!colliders.some(r => intersectsCircleRect(nx, ny, 13, r))) {
          enemy.x = nx; enemy.y = ny;
        }
      } else if (d <= 42 && enemy.attackCooldown <= 0 && player.invulnerable <= 0) {
        player.hp = Math.max(0, player.hp - 1);
        player.invulnerable = 0.85;
        enemy.attackCooldown = 1.1;
        $("hint").textContent = "أصابك حارس! ابتعد أو هاجم";
        messageTimer = 2;
        if (player.hp <= 0) {
          gameOver = true;
          $("overlayTitle").textContent = "انتهت المحاولة";
          $("overlayText").textContent = "جمع الذهب الذي حصلت عليه محفوظ في هذه الجولة فقط. أعد المحاولة وتجنب هجمات الحراس.";
          $("startButton").textContent = "حاول من جديد";
          $("overlay").classList.remove("hidden");
        }
      }
      if (enemy.phase > 0) enemy.phase = Math.max(0, enemy.phase - dt * 4);
    }

    if (messageTimer <= 0) $("hint").textContent = "تحرك نحو الأطلال وابحث عن البوابة الحجرية";
    camera.x = Math.max(0, Math.min(WORLD.width - W, player.x - W / 2));
    camera.y = Math.max(0, Math.min(WORLD.height - H, player.y - H / 2));
    if (elapsed - lastHud > 0.18) { updateHud(); lastHud = elapsed; }
  }

  function worldBegin() {
    ctx.save();
    ctx.translate(-Math.floor(camera.x), -Math.floor(camera.y));
  }

  function hash(x, y) {
    let n = (x * 374761393 + y * 668265263) | 0;
    n = (n ^ (n >>> 13)) * 1274126177;
    return ((n ^ (n >>> 16)) >>> 0) / 4294967295;
  }

  function drawGround() {
    ctx.fillStyle = "#5c7f4d";
    ctx.fillRect(camera.x, camera.y, W, H);
    const x0 = Math.floor(camera.x / TILE) - 1;
    const y0 = Math.floor(camera.y / TILE) - 1;
    const x1 = Math.ceil((camera.x + W) / TILE) + 1;
    const y1 = Math.ceil((camera.y + H) / TILE) + 1;
    for (let ty = y0; ty <= y1; ty++) {
      for (let tx = x0; tx <= x1; tx++) {
        const r = hash(tx, ty);
        const px = tx * TILE, py = ty * TILE;
        ctx.fillStyle = r < 0.12 ? "#638551" : r < 0.30 ? "#587b49" : "#5d804c";
        ctx.fillRect(px, py, TILE, TILE);
        if (r > 0.44) {
          ctx.fillStyle = r > 0.9 ? "#78965b" : "#4e7145";
          ctx.fillRect(px + 7 + r * 15, py + 9, 3, 3);
          ctx.fillRect(px + 27, py + 31 + r * 6, 2, 3);
        }
        if (r < 0.08) {
          ctx.fillStyle = "#7b985e";
          ctx.fillRect(px + 17, py + 8, 2, 7);
          ctx.fillRect(px + 14, py + 11, 7, 2);
        }
      }
    }

    // Sandy trail between the village and the old ruins.
    ctx.save();
    ctx.lineCap = "round";
    ctx.lineJoin = "round";
    ctx.strokeStyle = "#b79a68";
    ctx.lineWidth = 104;
    ctx.beginPath();
    ctx.moveTo(210, 900);
    ctx.bezierCurveTo(470, 820, 660, 940, 840, 780);
    ctx.bezierCurveTo(1010, 640, 1080, 630, 1250, 710);
    ctx.bezierCurveTo(1430, 775, 1500, 890, 1730, 810);
    ctx.bezierCurveTo(1920, 750, 2050, 660, 2150, 520);
    ctx.stroke();
    ctx.strokeStyle = "#d1b27b";
    ctx.lineWidth = 3;
    ctx.setLineDash([12, 18]);
    ctx.stroke();
    ctx.restore();

    // A small pond; the rectangle is used for collision.
    ctx.fillStyle = "#315f6a";
    ctx.beginPath(); ctx.ellipse(1200, 255, 170, 105, -0.15, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = "#88a99a"; ctx.lineWidth = 7; ctx.stroke();
    ctx.fillStyle = "#477f82";
    ctx.beginPath(); ctx.ellipse(1200, 255, 138, 78, -0.15, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = "#a1c2b0"; ctx.lineWidth = 2;
    for (let i = 0; i < 5; i++) {
      ctx.beginPath(); ctx.ellipse(1150 + i * 22, 235 + (i % 2) * 30, 23, 3, 0, 0, Math.PI * 2); ctx.stroke();
    }
  }

  function drawHouse(item) {
    const img = assets.exterior;
    if (img && img.complete && img.naturalWidth) {
      ctx.drawImage(img, 4, 24, 164, 112, item.x - item.w / 2, item.y - item.h, item.w, item.h);
    } else {
      ctx.fillStyle = "#806747"; ctx.fillRect(item.x - 70, item.y - 100, 140, 100);
      ctx.fillStyle = "#a74c35"; ctx.beginPath(); ctx.moveTo(item.x - 80, item.y - 100); ctx.lineTo(item.x, item.y - 155); ctx.lineTo(item.x + 80, item.y - 100); ctx.fill();
    }
    if (assets.flag && assets.flag.complete && assets.flag.naturalWidth) {
      const frame = Math.floor(elapsed * 7) % 12;
      ctx.drawImage(assets.flag, 0, frame * 48, 48, 48, item.x + 46, item.y - item.h - 40, 34, 34);
    }
  }

  function drawScenery() {
    const list = scenery.slice().sort((a, b) => a.y - b.y);
    for (const item of list) {
      const img = assets[item.kind];
      if (item.kind === "house") { drawHouse(item); continue; }
      if (img && img.complete && img.naturalWidth) {
        ctx.drawImage(img, item.x - item.w / 2, item.y - item.h, item.w, item.h);
      } else {
        ctx.fillStyle = item.kind.startsWith("ruin") ? "#827b70" : "#82724c";
        ctx.fillRect(item.x - item.w / 2, item.y - item.h / 2, item.w, item.h / 2);
      }
    }
  }

  function drawCitizen() {
    const img = assets.citizen;
    if (img && img.complete && img.naturalWidth) {
      const frame = Math.floor(elapsed * 5) % 6;
      ctx.drawImage(img, frame * 32, 0, 32, 32, npc.x - 18, npc.y - 38, 36, 36);
    } else {
      ctx.fillStyle = "#e1b57a"; ctx.fillRect(npc.x - 7, npc.y - 30, 14, 30);
    }
    ctx.fillStyle = "#19251d";
    ctx.fillRect(npc.x - 33, npc.y - 56, 66, 18);
    ctx.fillStyle = "#f1e6c8";
    ctx.font = "12px system-ui";
    ctx.textAlign = "center";
    ctx.fillText("حارس القرية", npc.x, npc.y - 43);
  }

  function drawEnemy(enemy) {
    if (!enemy.alive) return;
    const bob = Math.sin(elapsed * 5 + enemy.phase) * 2;
    ctx.save();
    ctx.translate(enemy.x, enemy.y + bob);
    // Temporary placeholder creature: replace with a CC0 animated monster sheet in the next pass.
    ctx.fillStyle = "#253b28";
    ctx.beginPath(); ctx.ellipse(0, 0, 20, 10, 0, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = enemy.phase > 1 ? "#f2d69a" : "#78bd65";
    ctx.beginPath(); ctx.ellipse(0, -15, 19, 16, 0, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = "#b7db91";
    ctx.beginPath(); ctx.ellipse(-6, -22, 6, 4, -0.2, 0, Math.PI * 2); ctx.ellipse(7, -22, 6, 4, 0.2, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = "#203223";
    ctx.beginPath(); ctx.arc(-5, -21, 2.2, 0, Math.PI * 2); ctx.arc(7, -21, 2.2, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = "#172019";
    ctx.fillRect(-18, -43, 36, 5);
    ctx.fillStyle = "#d15b4e";
    ctx.fillRect(-17, -42, 34 * Math.max(0, enemy.hp / enemy.maxHp), 3);
    ctx.restore();
  }

  function drawPlayer() {
    const row = ROW_BY_DIRECTION[player.facing] ?? 0;
    let kind = "idle", frames = 12, fps = 7;
    if (player.attackTimer > 0) { kind = "attack"; frames = 8; fps = 19; }
    else if (player.moving) { kind = "run"; frames = 8; fps = 10; }
    let frame = Math.floor(elapsed * fps) % frames;
    if (kind === "attack") frame = Math.min(7, Math.floor((0.42 - player.attackTimer) * fps));
    const img = assets[kind];
    ctx.save();
    ctx.translate(player.x, player.y);
    if (player.invulnerable > 0 && Math.floor(elapsed * 18) % 2 === 0) ctx.globalAlpha = 0.42;
    if (img && img.complete && img.naturalWidth) {
      ctx.drawImage(img, frame * 64, row * 64, 64, 64, -32, -48, 64, 64);
    } else {
      ctx.fillStyle = "#292c31"; ctx.fillRect(-9, -30, 18, 28);
      ctx.fillStyle = "#d7a979"; ctx.fillRect(-8, -42, 16, 14);
      ctx.fillStyle = "#b5b7b8"; ctx.fillRect(8, -28, 5, 25);
    }
    if (player.attackTimer > 0) {
      ctx.strokeStyle = "#f4e5b4";
      ctx.lineWidth = 4;
      ctx.beginPath();
      const swing = { up: -Math.PI / 2, down: Math.PI / 2, left: Math.PI, right: 0 }[player.facing];
      ctx.arc(0, -24, 35, swing - 0.85, swing + 0.85);
      ctx.stroke();
    }
    ctx.restore();
  }

  function drawGroundLabels() {
    ctx.save();
    ctx.fillStyle = "#253222cc";
    ctx.font = "bold 23px system-ui";
    ctx.textAlign = "center";
    ctx.fillText("القرية القديمة", 365, 390);
    ctx.fillText("طريق الأطلال", 1150, 1010);
    ctx.fillText("مدينة الأطلال", 1830, 360);
    ctx.restore();
  }

  function drawWorld() {
    worldBegin();
    drawGround();
    drawGroundLabels();
    const drawables = [
      ...scenery.map(item => ({ y: item.y, fn: () => {
        if (item.kind === "house") drawHouse(item);
        else {
          const img = assets[item.kind];
          if (img && img.complete && img.naturalWidth) ctx.drawImage(img, item.x - item.w / 2, item.y - item.h, item.w, item.h);
        }
      }})),
      { y: npc.y, fn: drawCitizen },
      ...enemies.filter(e => e.alive).map(e => ({ y: e.y, fn: () => drawEnemy(e) })),
      { y: player.y, fn: drawPlayer }
    ];
    drawables.sort((a, b) => a.y - b.y);
    for (const d of drawables) d.fn();
    worldEnd();
  }

  function worldEnd() { ctx.restore(); }

  function drawMinimap() {
    const mw = 118, mh = 78, x = W - mw - 18, y = 18;
    ctx.save();
    ctx.globalAlpha = 0.9;
    ctx.fillStyle = "#17241ddd";
    ctx.fillRect(x, y, mw, mh);
    ctx.strokeStyle = "#d1b475";
    ctx.strokeRect(x, y, mw, mh);
    ctx.fillStyle = "#668553";
    ctx.fillRect(x + 4, y + 4, mw - 8, mh - 8);
    ctx.strokeStyle = "#b99a6b"; ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.moveTo(x + 10, y + 58); ctx.lineTo(x + 42, y + 52); ctx.lineTo(x + 62, y + 40); ctx.lineTo(x + 95, y + 49); ctx.lineTo(x + 108, y + 17); ctx.stroke();
    ctx.fillStyle = "#e5d6a8";
    ctx.beginPath();
    ctx.arc(x + 4 + player.x / WORLD.width * (mw - 8), y + 4 + player.y / WORLD.height * (mh - 8), 3, 0, Math.PI * 2);
    ctx.fill();
    for (const enemy of enemies) {
      if (!enemy.alive) continue;
      ctx.fillStyle = "#d45e4f";
      ctx.beginPath();
      ctx.arc(x + 4 + enemy.x / WORLD.width * (mw - 8), y + 4 + enemy.y / WORLD.height * (mh - 8), 2, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  function render() {
    ctx.clearRect(0, 0, W, H);
    drawWorld();
    drawMinimap();
    if (!started) {
      ctx.fillStyle = "#fff";
      ctx.font = "14px system-ui";
      ctx.textAlign = "center";
      ctx.fillText("اضغط ابدأ المغامرة للعب", W / 2, H - 24);
    }
  }

  function loop(time) {
    const dt = Math.min(0.04, (time - lastTime) / 1000 || 0);
    lastTime = time;
    if (started) update(dt);
    render();
    requestAnimationFrame(loop);
  }

  updateAssetStatus();
  updateHud();
  requestAnimationFrame(loop);
})();
