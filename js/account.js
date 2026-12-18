/* account.js — registro, ingreso, perfil y pedidos del cliente */
import { sb, money, esc, toast, mountHeader, getUser, getProfile, errMessage, fmtDate, STATUS_LABEL,
  citaDia, citaHora, citaRango, ROL_LABEL } from './core.js?v=d22a67b6';

const authView = document.getElementById('authView');
const accountView = document.getElementById('accountView');
const authTitle = document.getElementById('authTitle');
const loginForm = document.getElementById('loginForm');
const signupForm = document.getElementById('signupForm');
const switchBox = document.getElementById('switchBox');
const loginBtn = document.getElementById('loginBtn');
const signupBtn = document.getElementById('signupBtn');

let modo = 'login';
let fase = 1;
let telefonoVerificado = '';   // teléfono confirmado en el paso 2
let telefonoToken = '';        // token de un solo uso de esa verificación
let otpDeadline = 0;           // timestamp (ms) en que vence el código
let otpTick = null;            // intervalo del cronómetro
let fallosCodigo = 0;          // intentos fallidos seguidos

function mostrarFase(n) {
  fase = n;
  document.querySelectorAll('#signupForm .fase').forEach((el) => {
    el.hidden = Number(el.dataset.fase) !== n;
  });
  document.querySelectorAll('#signupSteps .step').forEach((el, i) => {
    el.classList.toggle('on', i < n);
  });
  document.getElementById('authTitle').textContent = 'Crear cuenta';
  const primero = document.querySelector(`#signupForm .fase[data-fase="${n}"] input`);
  if (primero) primero.focus();
}

function setMode(next) {
  modo = next;
  const esAlta = next === 'signup';
  loginForm.hidden = esAlta;
  signupForm.hidden = !esAlta;
  switchBox.hidden = esAlta;
  authTitle.textContent = esAlta ? 'Crear cuenta' : 'Ingresar';
  if (esAlta) mostrarFase(1);
}

document.getElementById('goSignup').addEventListener('click', () => setMode('signup'));
document.getElementById('goLogin').addEventListener('click', () => setMode('login'));

/* --- paso 1: nombres y apellidos --- */
document.getElementById('f1Next').addEventListener('click', () => {
  const nombres = document.getElementById('sNombres').value.trim();
  const apellidos = document.getElementById('sApellidos').value.trim();
  if (!nombres) { toast('Escribí tus nombres', 'err'); document.getElementById('sNombres').focus(); return; }
  if (!apellidos) { toast('Escribí tus apellidos', 'err'); document.getElementById('sApellidos').focus(); return; }
  mostrarFase(2);
});

/* --- paso 2: WhatsApp (obligatorio, con verificación por código) --- */
const soloDigitos = (t) => String(t || '').replace(/[^0-9]/g, '');
const telefonoSV = (t) => {
  let d = soloDigitos(t);
  if (d.length === 11 && d.startsWith('503')) d = d.slice(3);
  return d;
};

/* --- cronómetro de validez del código --- */
function pararTimer() {
  if (otpTick) { clearInterval(otpTick); otpTick = null; }
  const t = document.getElementById('sTimer');
  if (t) t.style.display = 'none';
}

function pintarTimer() {
  const t = document.getElementById('sTimer');
  if (!t) return;
  const restante = otpDeadline - Date.now();
  if (restante <= 0) {
    bloquearCodigo('Código vencido — pedí uno nuevo');
    return;
  }
  const s = Math.ceil(restante / 1000);
  const mm = String(Math.floor(s / 60)).padStart(2, '0');
  const ss = String(s % 60).padStart(2, '0');
  t.textContent = `Vence en ${mm}:${ss}`;
  t.style.color = s <= 60 ? 'var(--warn,#e3b341)' : 'var(--muted)';
}

function arrancarTimer(ttlSeconds) {
  pararTimer();
  otpDeadline = Date.now() + (Number(ttlSeconds) || 180) * 1000;
  const t = document.getElementById('sTimer');
  if (t) t.style.display = '';
  document.getElementById('sCode').disabled = false;
  document.getElementById('f2Verify').disabled = false;
  pintarTimer();
  otpTick = setInterval(pintarTimer, 1000);
}

/* --- ayuda personalizada tras 3 fallos seguidos --- */
function mostrarAyuda() {
  const h = document.getElementById('sHelp');
  if (h) h.hidden = false;
  const wa = ((window.TS_CONFIG && window.TS_CONFIG.WHATSAPP) || '').replace(/[^0-9]/g, '');
  const a = document.getElementById('sHelpWa');
  if (a) {
    if (wa) {
      a.href = 'https://wa.me/' + wa + '?text=' +
        encodeURIComponent('Hola, estoy intentando crear mi cuenta y no me llega el código de verificación.');
      a.hidden = false;
    } else {
      a.hidden = true;
    }
  }
}

/* --- bloquea el campo de código (vencido o 3 fallos) --- */
function bloquearCodigo(texto) {
  const t = document.getElementById('sTimer');
  if (t) { t.textContent = texto; t.style.color = 'var(--err,#e33)'; }
  document.getElementById('sCode').disabled = true;
  document.getElementById('f2Verify').disabled = true;
  pararTimer();
}

document.getElementById('f2Send').addEventListener('click', async (e) => {
  const btn = e.currentTarget;
  const d = telefonoSV(document.getElementById('sPhone').value);
  if (d.length !== 8) {
    toast('Escribí un número de 8 dígitos (ej. 7123 4567)', 'err');
    document.getElementById('sPhone').focus();
    return;
  }
  btn.disabled = true;
  const original = btn.textContent;
  btn.textContent = 'Enviando…';
  try {
    const { data, error } = await sb.rpc('ts_phone_otp_send', { p_phone: d });
    if (error) { toast(errMessage(error), 'err'); return; }
    document.getElementById('sCodeBox').hidden = false;
    const mode = document.getElementById('sMode');
    mode.textContent = data.mode === 'demo'
      ? `Modo prueba: tu código es ${data.demo_code}`
      : 'Te lo enviamos por WhatsApp';
    mode.style.color = data.mode === 'demo' ? 'var(--warn,#e3b341)' : 'var(--muted)';
    if (data.mode === 'demo') document.getElementById('sCode').value = data.demo_code;
    fallosCodigo = 0;
    document.getElementById('sHelp').hidden = true;
    arrancarTimer(data.ttl_seconds);
    toast('Código enviado');
  } catch (err) {
    toast(errMessage(err) || 'No se pudo enviar', 'err');
  } finally {
    btn.disabled = false;
    btn.textContent = original;
  }
});

document.getElementById('f2Verify').addEventListener('click', async (e) => {
  const btn = e.currentTarget;
  const d = telefonoSV(document.getElementById('sPhone').value);
  const code = document.getElementById('sCode').value.trim();
  if (d.length !== 8) { toast('Revisá el número', 'err'); document.getElementById('sPhone').focus(); return; }
  if (!code) { toast('Escribí el código que te llegó', 'err'); document.getElementById('sCode').focus(); return; }
  btn.disabled = true;
  btn.textContent = 'Verificando…';
  try {
    const { data, error } = await sb.rpc('ts_phone_otp_verify', { p_phone: d, p_code: code });
    if (error) {
      const msg = errMessage(error) || '';
      if (/incorrecto|intentos/i.test(msg)) fallosCodigo += 1;
      toast(msg || 'Código incorrecto', 'err');
      if (fallosCodigo >= 3) {
        mostrarAyuda();
        bloquearCodigo('Código bloqueado — pedí uno nuevo');
      }
      return;
    }
    fallosCodigo = 0;
    pararTimer();
    document.getElementById('sHelp').hidden = true;
    telefonoVerificado = data.phone;
    telefonoToken = data.token;
    toast('¡WhatsApp verificado!');
    mostrarFase(3);
  } catch (err) {
    toast(errMessage(err) || 'No se pudo verificar', 'err');
  } finally {
    btn.textContent = 'Verificar y continuar';
    if (fallosCodigo < 3) btn.disabled = false;
  }
});

document.getElementById('f2Resend').addEventListener('click', () => {
  document.getElementById('f2Send').click();
});

// Enter en el número → enviar; Enter en el código → verificar
document.getElementById('sPhone').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') { e.preventDefault(); document.getElementById('f2Send').click(); }
});
document.getElementById('sCode').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') { e.preventDefault(); document.getElementById('f2Verify').click(); }
});

/* --- ingresar --- */
loginForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  const email = document.getElementById('lEmail').value.trim();
  const password = document.getElementById('lPass').value;
  loginBtn.disabled = true;
  const original = loginBtn.textContent;
  loginBtn.textContent = 'Entrando…';
  try {
    const { error } = await sb.auth.signInWithPassword({ email, password });
    if (error) throw error;
    toast('Sesión iniciada');
    await render();
  } catch (err) {
    const m = errMessage(err);
    toast(/Invalid login/i.test(m) ? 'Correo o contraseña incorrectos.' : m, 'err');
  } finally {
    loginBtn.disabled = false;
    loginBtn.textContent = original;
  }
});

/* --- olvidé la contraseña o el usuario --- */
const recoverBox = document.getElementById('recoverBox');
const resetBox = document.getElementById('resetBox');

function ocultarTodo() {
  loginForm.hidden = true;
  signupForm.hidden = true;
  switchBox.hidden = true;
  document.getElementById('pendingBox').hidden = true;
  const cbox = document.getElementById('confirmadoBox'); if (cbox) cbox.hidden = true;
  recoverBox.hidden = true;
  resetBox.hidden = true;
}

function mostrarRecover() {
  ocultarTodo();
  authTitle.textContent = 'Recuperar acceso';
  const r = document.getElementById('rEmail');
  if (!r.value) r.value = document.getElementById('lEmail').value.trim();
  document.getElementById('rState').textContent = '';
  recoverBox.hidden = false;
  r.focus();
  recoverBox.scrollIntoView({ behavior: 'smooth', block: 'center' });
}

function volverLogin() {
  ocultarTodo();
  setMode('login');
}

document.getElementById('forgotBtn').addEventListener('click', mostrarRecover);
document.getElementById('rBack').addEventListener('click', volverLogin);

document.getElementById('rSend').addEventListener('click', async () => {
  const email = document.getElementById('rEmail').value.trim();
  const st = document.getElementById('rState');
  const btn = document.getElementById('rSend');
  if (!email) { document.getElementById('rEmail').focus(); return; }
  btn.disabled = true;
  btn.textContent = 'Enviando…';
  try {
    const { error } = await sb.auth.resetPasswordForEmail(email, {
      redirectTo: location.origin + '/cuenta.html',
    });
    if (error) throw error;
    // Supabase nunca revela si el correo tiene cuenta: respondemos igual siempre.
    st.textContent = 'Si ese correo tiene cuenta, el enlace ya va en camino. Revisá también la carpeta de spam.';
  } catch (err) {
    const m = errMessage(err);
    st.textContent = /rate limit|too many/i.test(m)
      ? 'Esperá un minuto antes de pedir otro enlace.'
      : 'No pudimos enviarlo: ' + m;
  } finally {
    btn.disabled = false;
    btn.textContent = 'Enviarme el enlace';
  }
});

/* --- volver desde el enlace del correo --- */
let modoRecuperacion = false;
let _hash0 = location.hash || '';
let nuevoConfirmado = /type=signup/.test(_hash0) || (/access_token=/.test(_hash0) && !/type=recovery/.test(_hash0)) || new URLSearchParams(location.search).get('confirmado') === '1';

function mostrarReset() {
  modoRecuperacion = true;
  ocultarTodo();
  authTitle.textContent = 'Nueva contraseña';
  document.getElementById('nState').textContent = '';
  resetBox.hidden = false;
  document.getElementById('nPass').focus();
}

sb.auth.onAuthStateChange((event) => {
  if (event === 'PASSWORD_RECOVERY') mostrarReset();
  if (event === 'SIGNED_IN') {
    // correo recién confirmado (pestaña del enlace) o confirmado en otra pestaña
    const pb = document.getElementById('pendingBox');
    if (nuevoConfirmado || (pb && !pb.hidden)) {
      document.getElementById('authView').hidden = false;
      document.getElementById('accountView').hidden = true;
      mostrarConfirmado();
    }
  }
});
if (/type=recovery/.test(location.hash || '')) mostrarReset();

document.getElementById('nSave').addEventListener('click', async () => {
  const p1 = document.getElementById('nPass').value;
  const p2 = document.getElementById('nPass2').value;
  const st = document.getElementById('nState');
  const btn = document.getElementById('nSave');
  if (p1.length < 8) { st.textContent = 'La contraseña necesita al menos 8 caracteres.'; return; }
  if (p1 !== p2) { st.textContent = 'Las dos contraseñas no coinciden.'; return; }
  btn.disabled = true;
  btn.textContent = 'Guardando…';
  try {
    const { error } = await sb.auth.updateUser({ password: p1 });
    if (error) throw error;
    st.textContent = 'Contraseña cambiada. Entrando…';
    history.replaceState(null, '', location.pathname);
    modoRecuperacion = false;
    await render();
  } catch (err) {
    st.textContent = errMessage(err);
  } finally {
    btn.disabled = false;
    btn.textContent = 'Guardar y entrar';
  }
});

/* --- cuenta creada, pendiente de confirmar el correo --- */
let correoPendiente = '';

function mostrarPendiente(email) {
  correoPendiente = email;
  loginForm.hidden = true;
  signupForm.hidden = true;
  switchBox.hidden = true;
  authTitle.textContent = 'Revisá tu correo';
  const box = document.getElementById('pendingBox');
  document.getElementById('pendingEmail').textContent = email;
  document.getElementById('resendState').textContent = '';
  box.hidden = false;
  box.scrollIntoView({ behavior: 'smooth', block: 'center' });
}

function mostrarConfirmado() {
  ocultarTodo();
  const t = document.getElementById('authTitle'); if (t) t.textContent = '¡Cuenta confirmada!';
  const cb = document.getElementById('confirmadoBox');
  if (cb) { cb.hidden = false; cb.scrollIntoView({ behavior: 'smooth', block: 'center' }); }
}
document.getElementById('finishBtn')?.addEventListener('click', () => { location.href = 'index.html'; });

document.getElementById('resendBtn').addEventListener('click', async () => {
  const btn = document.getElementById('resendBtn');
  const st = document.getElementById('resendState');
  btn.disabled = true;
  btn.textContent = 'Enviando…';
  try {
    const { error } = await sb.auth.resend({
      type: 'signup',
      email: correoPendiente,
      options: { emailRedirectTo: location.origin + location.pathname.replace(/\/[^/]*$/, '/') + 'cuenta.html' },
    });
    if (error) throw error;
    st.textContent = 'Enviado de nuevo. Esperá un minuto antes de pedir otro.';
  } catch (err) {
    const m = errMessage(err);
    st.textContent = /rate limit|too many/i.test(m)
      ? 'Esperá un momento antes de pedir otro correo.'
      : 'No pudimos reenviarlo: ' + m;
  } finally {
    btn.disabled = false;
    btn.textContent = 'Reenviar el correo';
  }
});

/* --- crear cuenta --- */
signupForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  const nombres = document.getElementById('sNombres').value.trim();
  const apellidos = document.getElementById('sApellidos').value.trim();
  const email = document.getElementById('sEmail').value.trim();
  const password = document.getElementById('sPass').value;
  const fullName = `${nombres} ${apellidos}`.trim();

  if (!nombres || !apellidos) { toast('Faltan tus nombres o apellidos', 'err'); return mostrarFase(1); }
  if (!email) { toast('Escribí tu correo', 'err'); document.getElementById('sEmail').focus(); return; }
  if (!password || password.length < 8) {
    toast('La contraseña necesita al menos 8 caracteres', 'err');
    document.getElementById('sPass').focus(); return;
  }

  // El WhatsApp se verifica obligatoriamente en el paso 2: sin token no se crea la cuenta.
  if (!telefonoVerificado || !telefonoToken) {
    toast('Verificá tu WhatsApp antes de continuar', 'err');
    return mostrarFase(2);
  }

  signupBtn.disabled = true;
  signupBtn.textContent = 'Creando…';
  try {
    const homeUrl = location.origin + location.pathname.replace(/\/[^/]*$/, '/');
    const { data, error } = await sb.auth.signUp({
      email,
      password,
      options: {
        data: {
          full_name: fullName,
          nombres,
          apellidos,
          phone: telefonoVerificado || null,
          phone_token: telefonoToken || null,
        },
        emailRedirectTo: `${homeUrl}cuenta.html`,
      },
    });
    if (error) throw error;

    const yaExiste = data?.user && Array.isArray(data.user.identities) && data.user.identities.length === 0;
    if (yaExiste) {
      toast('Ese correo ya tiene cuenta. Probá iniciar sesión.', 'err');
      return setMode('login');
    }

    // El teléfono ya quedó verificado en el paso 2: el trigger de la cuenta
    // (ts_handle_new_user) reclamó el OTP y marcó phone_verified = true.

    // El correo se puede verificar después: si el alta no devolvió sesión directa,
    // probamos entrar (el trigger ya auto-confirmó el correo en la BD).
    if (!data.session) {
      const si = await sb.auth.signInWithPassword({ email, password });
      if (si.error || !si.data.session) {
        mostrarPendiente(email);
        return;
      }
    }

    // sigue el paso 4: referido (ya hay sesión iniciada)
    mostrarFase(4);
  } catch (err) {
    toast(errMessage(err), 'err');
  } finally {
    signupBtn.disabled = false;
    signupBtn.textContent = 'Crear cuenta';
  }
});

/* --- paso 4: referido (¿alguien te invitó?) --- */
async function finalizarAlta(codigo) {
  if (codigo) {
    const btnFinish = document.getElementById('refFinish');
    const btnSkip = document.getElementById('refSkip');
    if (btnFinish) { btnFinish.disabled = true; btnFinish.textContent = 'Aplicando…'; }
    if (btnSkip) btnSkip.disabled = true;
    const r = await sb.rpc('ts_redeem_referral', { p_code: codigo });
    if (btnFinish) { btnFinish.disabled = false; btnFinish.textContent = 'Aplicar y entrar'; }
    if (btnSkip) btnSkip.disabled = false;

    // fallo suave (JSON ok:false) o excepción (r.error)
    const motivo = (r.data && r.data.ok === false && r.data.reason) || (r.error && String(r.error.message || '')) || '';
    if (motivo) {
      const textos = {
        sin_codigo: 'Escribí el código de tu amiga.',
        codigo_invalido: 'Ese código no existe. Revisalo o pedíselo de nuevo a tu amiga.',
        propio_codigo: 'Ese es tu propio código. Pedí el de tu amiga.',
        ya_referido: 'Ya tenés una invitación registrada.',
      };
      toast(textos[motivo] || 'No pudimos registrar tu invitación: ' + motivo, 'err');
      return; // permite reintentar o saltar
    }

    const cupon = r.data && r.data.cupon;
    toast(cupon
      ? `¡Listo! Tu cupón por referida: ${cupon} · 10% · 30 días`
      : 'Invitación registrada');
  }
  await render();
}

document.getElementById('refSi')?.addEventListener('click', () => {
  document.getElementById('refCodeBox').hidden = false;
  document.getElementById('sRefCode').focus();
});
document.getElementById('refNo')?.addEventListener('click', () => finalizarAlta(null));
document.getElementById('refFinish')?.addEventListener('click', () => {
  const code = document.getElementById('sRefCode').value.trim();
  if (!code) { toast('Escribí el código o elegí "Saltar este paso"', 'err'); document.getElementById('sRefCode').focus(); return; }
  finalizarAlta(code);
});
document.getElementById('refSkip')?.addEventListener('click', () => finalizarAlta(null));

document.getElementById('logoutBtn').addEventListener('click', async () => {
  await sb.auth.signOut();
  location.reload();
});

document.getElementById('profileForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  const user = await getUser();
  if (!user) return;
  const btn = e.target.querySelector('button[type=submit]');
  if (btn) { btn.disabled = true; btn.textContent = 'Guardando…'; }
  const nombre = document.getElementById('pName').value.trim();
  if (!nombre) {
    if (btn) { btn.disabled = false; btn.textContent = 'Guardar cambios'; }
    return toast('El nombre no puede quedar vacío', 'err');
  }

  const partes = partesDireccion();
  const direccionTexto = textoDireccion(partes) || null;

  const { data, error } = await sb.rpc('ts_update_my_profile', {
    p_full_name: nombre,
    p_dui: document.getElementById('pDui').value.trim() || null,
    p_address: direccionTexto,
    p_phone: document.getElementById('pPhoneEdit').value.trim() || null,
    p_address_parts: partes,
  });
  if (btn) { btn.disabled = false; btn.textContent = 'Guardar cambios'; }
  if (error) return toast(errMessage(error), 'err');

  // correo editable: si cambió, pedimos el cambio en Auth (envía confirmación al nuevo)
  const nuevoEmail = document.getElementById('pEmailView').value.trim();
  let correoMsg = '';
  if (nuevoEmail && nuevoEmail.toLowerCase() !== (user.email || '').toLowerCase()) {
    const { error: eEmail } = await sb.auth.updateUser({ email: nuevoEmail });
    correoMsg = eEmail
      ? 'No pudimos cambiar el correo: ' + errMessage(eEmail)
      : 'Te enviamos un enlace para confirmar el nuevo correo.';
  }

  cerrarEdicion();
  await render();

  if (data?.phone_changed) {
    toast('Datos guardados. Como cambiaste el número, tenés que verificarlo de nuevo.', 'err');
    const done = document.getElementById('waDone');
    const form = document.getElementById('waForm');
    if (done) done.hidden = true;
    if (form) form.hidden = false;
    const panel = document.getElementById('dataPanel');
    if (panel) panel.open = true;
    document.getElementById('whatsapp')?.scrollIntoView({ behavior: 'smooth', block: 'center' });
    setTimeout(() => document.getElementById('vPhone')?.focus(), 400);
  } else {
    toast(correoMsg || 'Datos actualizados');
  }

  // si vino desde el checkout, lo devolvemos a terminar la compra
  try {
    if (sessionStorage.getItem('ts_return') === 'checkout') {
      sessionStorage.removeItem('ts_return');
      setTimeout(() => { location.href = 'checkout.html'; }, 900);
    }
  } catch {}
});

/* ---- alternar entre ver y editar datos ---- */
function abrirEdicion() {
  const v = document.getElementById('profileView');
  const f = document.getElementById('profileForm');
  const b = document.getElementById('pEdit');
  if (v) v.hidden = true;
  if (f) f.hidden = false;
  if (b) b.hidden = true;
  document.getElementById('pName')?.focus();
}
function cerrarEdicion() {
  const v = document.getElementById('profileView');
  const f = document.getElementById('profileForm');
  const b = document.getElementById('pEdit');
  if (v) v.hidden = false;
  if (f) f.hidden = true;
  if (b) b.hidden = false;
}
document.getElementById('pEdit')?.addEventListener('click', abrirEdicion);

/* ---- datos fiscales (CCF / factura) ---- */
function pintarEstadoFiscal(profile) {
  const hint = document.getElementById('fHint');
  if (!hint) return;
  const listo = !!(profile?.nit && profile?.nrc);
  hint.innerHTML = listo
    ? '<span style="color:var(--ok,#2e7d5b)">✓ Tus datos fiscales están completos.</span> La dirección del CCF es la de entrega que tenés guardada.'
    : 'La dirección del CCF es la de entrega que tenés guardada.';
}

document.getElementById('fSave')?.addEventListener('click', async () => {
  const btn = document.getElementById('fSave');
  const nombre = (document.getElementById('fName')?.value || '').trim();
  const nit = (document.getElementById('fNit')?.value || '').trim();
  const nrc = (document.getElementById('fNrc')?.value || '').trim();
  if (btn) { btn.disabled = true; btn.textContent = 'Guardando…'; }

  const { error } = await sb.rpc('ts_update_my_fiscal', {
    p_billing_name: nombre || null,
    p_nit: nit || null,
    p_nrc: nrc || null,
  });

  if (btn) { btn.disabled = false; btn.textContent = 'Guardar datos fiscales'; }
  if (error) return toast(errMessage(error), 'err');

  toast('Datos de facturación guardados');
  await render();
});
/* ---- cambiar fecha o cancelar un pedido desde Mis pedidos ---- */
const fmtDiaLargo = (iso) => {
  try {
    return new Date(iso + 'T12:00:00').toLocaleDateString('es-SV', {
      weekday: 'long', day: 'numeric', month: 'long',
    });
  } catch { return iso; }
};

function hojaPedido({ titulo, html, textoOk, peligro = false, alMontar }) {
  return new Promise((resolve) => {
    const capa = document.createElement('div');
    capa.style.cssText = 'position:fixed;inset:0;background:rgba(0,0,0,.5);display:flex;align-items:flex-end;justify-content:center;z-index:99999';
    capa.innerHTML = `
      <div style="background:#fff;color:#111;width:100%;max-width:520px;border-radius:16px 16px 0 0;padding:1.05rem 1rem 1.2rem;max-height:88vh;overflow:auto;box-shadow:0 -8px 30px rgba(0,0,0,.3)">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:.5rem;margin-bottom:.45rem">
          <h3 style="margin:0;font-size:1rem">${esc(titulo)}</h3>
          <button type="button" data-x style="background:none;border:0;font-size:1.25rem;line-height:1;color:#777;cursor:pointer">✕</button>
        </div>
        ${html}
        <div style="display:flex;gap:.5rem;margin-top:.9rem">
          <button class="btn ghost" type="button" data-x style="flex:1">Volver</button>
          <button class="btn" type="button" data-ok style="flex:1.3;${peligro ? 'border-color:#c0392b;color:#c0392b;background:#fff' : ''}">${esc(textoOk)}</button>
        </div>
      </div>`;
    document.body.appendChild(capa);
    const cerrar = (v) => { capa.remove(); resolve(v); };
    capa.querySelectorAll('[data-x]').forEach((b) => { b.onclick = () => cerrar(null); });
    capa.addEventListener('click', (ev) => { if (ev.target === capa) cerrar(null); });
    capa.querySelector('[data-ok]').onclick = () => {
      const campo = capa.querySelector('[data-motivo]');
      const motivo = (campo?.value || '').trim();
      if (campo?.dataset.requerido === 'si' && motivo.length < 4) {
        campo.style.borderColor = '#c0392b';
        const aviso = capa.querySelector('[data-aviso]');
        if (aviso) aviso.textContent = 'Escribí el motivo (mínimo 4 letras)';
        campo.focus();
        return;
      }
      cerrar({ motivo, slot: capa.querySelector('[data-slot]')?.value || '' });
    };
    try { alMontar?.(capa); } catch { /* si falla el montaje, la hoja sigue usable */ }
  });
}

function mensajeDeError(err) {
  return err?.context
    ? err.context.clone().json().then((j) => j?.message || err.message).catch(() => err.message)
    : Promise.resolve(err?.message || 'No se pudo completar');
}

document.addEventListener('click', async (ev) => {
  const bt = ev.target.closest('[data-cancelar]');
  if (bt) {
    ev.preventDefault();
    const id = bt.dataset.cancelar;
    bt.disabled = true;
    const r = await hojaPedido({
      titulo: 'Cancelar pedido',
      textoOk: 'Sí, cancelar',
      peligro: true,
      html: `<p class="small" style="margin:.15rem 0 .55rem">El producto vuelve al inventario. Si pagaste con tarjeta, el reembolso queda en proceso.</p>
        <div class="field"><label>¿Por qué lo cancelás? (opcional)</label>
        <textarea data-motivo rows="2" placeholder="Ej: ya no lo necesito"></textarea></div>`,
    });
    bt.disabled = false;
    if (!r) return;
    const { data, error } = await sb.rpc('ts_my_cancel_order', { p_order_id: id, p_reason: r.motivo || null });
    if (error) return toast(String(await mensajeDeError(error)), 'err');
    toast(data?.reembolso_pendiente
      ? `Pedido cancelado. Reembolso de ${money(data.reembolso)} en proceso.`
      : 'Pedido cancelado');
    await render();
    return;
  }

  const br = ev.target.closest('[data-resched]');
  if (br) {
    ev.preventDefault();
    const id = br.dataset.resched;
    br.disabled = true;
    const { data, error } = await sb.rpc('ts_slots_available', { p_point: null, p_days: 28, p_include_today: true });
    br.disabled = false;
    if (error) return toast(errMessage(error), 'err');

    const slots = (data || []).filter((s) => s.left > 0);
    if (!slots.length) return toast('No hay fechas libres por ahora. Escribinos por WhatsApp.', 'err');
    const dias = [...new Set(slots.map((s) => s.date))];

    const r = await hojaPedido({
      titulo: 'Cambiar fecha de entrega',
      textoOk: 'Confirmar cambio',
      html: `<p class="small" style="margin:.15rem 0 .55rem">Tenés <b>un</b> cambio de fecha por pedido.</p>
        <div class="field"><label>Día</label><select data-dia>${dias.map((d) => `<option value="${d}">${fmtDiaLargo(d)}</option>`).join('')}</select></div>
        <div class="field"><label>Hora y punto de entrega</label><select data-slot></select></div>
        <div class="field"><label>¿Por qué lo cambiás?</label>
          <textarea data-motivo data-requerido="si" rows="2" placeholder="Ej: me surgió un compromiso"></textarea></div>
        <p class="hint" data-aviso style="color:#c0392b;margin:.1rem 0 0"></p>`,
      alMontar: (capa) => {
        const selDia = capa.querySelector('[data-dia]');
        const selSlot = capa.querySelector('[data-slot]');
        const pintar = () => {
          const delDia = slots.filter((s) => s.date === selDia.value);
          selSlot.innerHTML = delDia
            .map((s) => `<option value="${s.id}">${s.start} · ${esc(s.point_name)}</option>`)
            .join('');
        };
        selDia.onchange = pintar;
        pintar();
      },
    });
    if (!r) return;

    const res = await sb.rpc('ts_my_reschedule_order', {
      p_order_id: id, p_slot_id: r.slot, p_reason: r.motivo,
    });
    if (res.error) return toast(String(await mensajeDeError(res.error)), 'err');

    toast(`Listo: ${res.data.nueva_hora} del ${fmtDiaLargo(res.data.nueva_fecha)} en ${res.data.punto}`);
    await render();
  }
});

/* ---- bandeja de mensajes del cliente ---- */
function tarjetaMensaje(m) {
  const pendiente = m.action && !m.action_result && !m.vencida;
  let accion = '';

  if (pendiente) {
    let falta = '';
    if (m.action_due_at) {
      const mins = Math.round((new Date(m.action_due_at) - Date.now()) / 60000);
      if (mins > 0) {
        const largo = mins >= 120;
        const txt = largo
          ? `${Math.round(mins / 60)} horas`
          : `${mins} minuto${mins === 1 ? '' : 's'}`;
        falta = `<p class="hint" style="margin:.35rem 0 0;color:#b45309">Te queda${largo ? 'n' : ''} ${txt} para responder.</p>`;
      }
    }
    // el aviso de inasistencia solo permite elegir un día nuevo
    const soloReagenda = m.action === 'reagenda_obligatoria';
    accion = `${falta}
      <div style="display:flex;gap:.45rem;flex-wrap:wrap;margin-top:.6rem">
        ${soloReagenda ? '' : `<button class="btn sm primary" type="button" data-msg-llego="${m.id}">Sí, voy a llegar</button>`}
        <button class="btn sm ${soloReagenda ? 'primary' : 'ghost'}" type="button" data-msg-reagenda="${m.id}">${soloReagenda ? 'Elegir nuevo día' : 'Cambiar la fecha'}</button>
        ${soloReagenda ? '' : `<button class="btn sm ghost" type="button" style="border-color:#c0392b;color:#c0392b" data-msg-cancela="${m.id}">Cancelar</button>`}
      </div>`;
  } else if (m.vencida) {
    accion = m.action === 'reagenda_obligatoria'
      ? `<p class="hint" style="margin:.35rem 0 0;color:#b45309">Se venció el plazo para elegir un nuevo día. El pedido se cancela automáticamente.</p>`
      : `<p class="hint" style="margin:.35rem 0 0;color:#b45309">El plazo venció. El transportista te va a llamar al número de tu cuenta.</p>`;
  } else if (m.action_result) {
    const txt = {
      llego: 'Confirmaste que vas a llegar.',
      reagenda: 'Pediste cambiar la fecha.',
      cancela: 'Cancelaste el pedido.',
      sin_respuesta: 'No respondiste a tiempo. El transportista te va a llamar al número de tu cuenta.',
      confirmado_telefono: 'Confirmaste por teléfono.',
      vencido_sin_reagenda: 'Se venció el plazo y el pedido se canceló. Te devolvemos el dinero.',
    }[m.action_result] || m.action_result;
    const color = ['sin_respuesta', 'cerrado', 'vencido_sin_reagenda'].includes(m.action_result) ? '#b45309' : '#2e7d5b';
    accion = `<p class="hint" style="margin:.35rem 0 0;color:${color}">${esc(txt)}</p>`;
  }

  return `
    <div style="padding:.65rem 0;border-bottom:1px solid var(--line)">
      <div style="display:flex;justify-content:space-between;gap:.5rem;align-items:baseline">
        <b style="font-size:.94rem">${esc(m.title)}</b>
        <span class="small muted" style="white-space:nowrap">${fmtDate(m.created_at)}</span>
      </div>
      <p class="small" style="margin:.3rem 0 0">${esc(m.body)}</p>
      ${accion}
    </div>`;
}

async function pintarBandeja() {
  const card = document.getElementById('inboxCard');
  const list = document.getElementById('inboxList');
  const badge = document.getElementById('inboxBadge');
  if (!card || !list) return;

  const { data, error } = await sb.rpc('ts_my_messages');
  if (error) { card.hidden = true; return; }

  const msgs = data || [];
  if (!msgs.length) { card.hidden = true; return; }

  card.hidden = false;
  const sinLeer = msgs.filter((m) => !m.leido).length;
  if (badge) {
    badge.textContent = String(sinLeer);
    badge.hidden = sinLeer === 0;
  }
  list.innerHTML = msgs.slice(0, 8).map(tarjetaMensaje).join('');
}

document.addEventListener('click', async (ev) => {
  const llego = ev.target.closest('[data-msg-llego]');
  if (llego) {
    ev.preventDefault();
    const r = await sb.rpc('ts_message_respond', { p_message_id: llego.dataset.msgLlego, p_action: 'llego' });
    if (r.error) return toast(String(await mensajeDeError(r.error)), 'err');
    toast('Confirmado. Te esperamos.');
    await pintarBandeja();
    await render();
    return;
  }

  const reag = ev.target.closest('[data-msg-reagenda]');
  if (reag) {
    ev.preventDefault();
    const r = await sb.rpc('ts_message_respond', { p_message_id: reag.dataset.msgReagenda, p_action: 'reagenda' });
    if (r.error && !/ya respondiste/i.test(String(r.error.message))) {
      return toast(String(await mensajeDeError(r.error)), 'err');
    }
    await pintarBandeja();
    const boton = document.querySelector('[data-resched]');
    if (boton) boton.click();
    else toast('Entrá a tu pedido y usá "Reagendar" para elegir la nueva fecha.', 'err');
    return;
  }

  const canc = ev.target.closest('[data-msg-cancela]');
  if (canc) {
    ev.preventDefault();
    const r = await sb.rpc('ts_message_respond', { p_message_id: canc.dataset.msgCancela, p_action: 'cancela' });
    if (r.error) return toast(String(await mensajeDeError(r.error)), 'err');
    toast('Pedido cancelado.');
    await render();
  }
});

document.getElementById('pCancel')?.addEventListener('click', async () => {
  cerrarEdicion();
  await render(); // descarta cambios sin guardar
});

async function renderOrders(user) {
  const list = document.getElementById('ordersList');
  const empty = document.getElementById('ordersEmpty');
  const hist = document.getElementById('ordersHistory');
  const histEmpty = document.getElementById('historyEmpty');

  const { data, error } = await sb
    .from('ts_orders')
    .select('*, ts_order_items(*)')
    .eq('user_id', user.id)
    .order('created_at', { ascending: false })
    .limit(40);

  if (error) {
    list.innerHTML = `<p class="small" style="color:var(--bad)">${esc(errMessage(error))}</p>`;
    return;
  }

  const cerrrados = ['entregado', 'cancelado', 'reembolsado'];
  const activos = (data || []).filter((o) => !cerrrados.includes(o.status));
  const pasados = (data || []).filter((o) => cerrrados.includes(o.status));

  if (empty) empty.hidden = activos.length > 0;
  if (histEmpty) histEmpty.hidden = pasados.length > 0;

  estadosVistos.clear();
  (data || []).forEach((o) => estadosVistos.set(o.id, o.status));

  list.innerHTML = activos.map((o) => tarjetaPedido(o, false)).join('');
  hist.innerHTML = pasados.map((o) => tarjetaPedido(o, true)).join('');
}

function tarjetaPedido(o, esHistorial) {
  const items = o.ts_order_items || [];
  const n = items.reduce((s, i) => s + i.qty, 0);
  const payLink = o.status === 'pendiente_pago'
    ? `<a class="btn primary small" href="pago.html?order=${o.id}">Pagar</a>`
    : '';

  // El ticket acompaña la compra: disponible desde que se paga.
  const botonTicket = `<a class="btn sm ghost" href="documento.html?order=${o.id}&tipo=ticket" target="_blank" style="margin-top:.5rem">🧾 Ticket</a>`;

  // Compra cerrada y aceptada: no se sigue, ni se reagenda, ni se cancela.
  const recompra = esHistorial && o.status === 'entregado'
    ? `${botonTicket}
       <a class="btn sm ghost" href="documento.html?order=${o.id}&tipo=ccf" target="_blank" style="margin-top:.5rem">📄 Factura</a>
       <button class="btn sm" data-rebuy="${o.id}" type="button" style="margin-top:.5rem">Volver a comprar</button>`
    : '';

  const ticketActivo = !esHistorial && ['pagado', 'en_preparacion', 'listo', 'en_ruta'].includes(o.status)
    ? botonTicket
    : '';

  // solo se puede mover o cancelar mientras el pedido no esté cerrado ni en camino
  const movible = !esHistorial && !['en_ruta', 'entregado', 'cancelado', 'reembolsado'].includes(o.status);
  const yaCambio = Number(o.voluntary_reschedules || 0) > 0;
  const botonReagendar = yaCambio
    ? `<button class="btn sm ghost" type="button" disabled title="Ya usaste el cambio de fecha de este pedido"
              style="margin-top:.5rem;opacity:.5;cursor:not-allowed">📅 Reagendar (usado)</button>`
    : `<button class="btn sm ghost" data-resched="${o.id}" type="button" style="margin-top:.5rem">📅 Reagendar</button>`;
  const cambio = movible
    ? `${botonReagendar}
       <button class="btn sm ghost" data-cancelar="${o.id}" type="button" style="margin-top:.5rem;border-color:#c0392b;color:#c0392b">Cancelar pedido</button>`
    : '';

  return `
    <div class="order-card" data-order="${o.id}" style="${esHistorial ? 'opacity:.92' : ''}">
      <div class="order-head">
        <div>
          <span class="order-code">${esc(o.code)}</span>
          <div class="small muted">${fmtDate(o.created_at)} · ${n} artículo(s) · ${o.fulfillment === 'retiro' ? 'Retiro' : 'Envío'}</div>
        </div>
        <div style="display:flex;gap:.5rem;align-items:center">
          <span class="badge ${o.status}">${STATUS_LABEL[o.status] || o.status}</span>
          ${payLink}
        </div>
      </div>
      <div class="small" style="margin-top:.55rem">
        ${items.map((i) => `${esc(i.name)} ×${i.qty}`).join(' · ')}
      </div>
      <div class="summary-row total" style="border-top:1px solid var(--line);margin-top:.5rem;padding-top:.45rem">
        <span>Total</span><span>${money(o.total)}</span>
      </div>
      <div class="order-track" hidden></div>
      <div style="display:flex;gap:.5rem;align-items:center;flex-wrap:wrap">
        ${esHistorial ? '' : `<button class="btn sm ghost" data-track="${o.id}" type="button" style="margin-top:.5rem">Seguir mi pedido</button>`}
        ${o.status === 'entregado' ? `<a class="btn sm ghost" href="acta.html?order=${o.id}" style="margin-top:.5rem">📄 Acta de entrega</a>` : ''}
        ${ticketActivo}
        ${recompra}
        ${cambio}
      </div>
    </div>`;
}

/* ---------- actualización en vivo ---------- */
let canalPedidos = null;
let usuarioVivo = null;
let timerVivo = null;
const abiertos = new Set();        // pedidos con el detalle desplegado
const estadosVistos = new Map();   // último estado conocido de cada pedido

// Redibuja la lista sin cerrar el detalle que el cliente tenga abierto.
async function sincronizarPedidos() {
  if (!usuarioVivo) return;
  await renderOrders(usuarioVivo);
  abiertos.forEach((id) => {
    const card = document.querySelector(`.order-card[data-order="${id}"]`);
    const cont = card?.querySelector('.order-track');
    if (card && cont) abrirSeguimiento(id, cont);
    else abiertos.delete(id);
  });
}

// Escucha los cambios del pedido: lo que el admin mueve aparece acá al instante.
function escucharPedidos(user) {
  silenciarPedidos();
  usuarioVivo = user;
  canalPedidos = sb
    .channel('pedidos-cliente-' + user.id)
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_orders', filter: `user_id=eq.${user.id}` },
      (payload) => {
        const nuevo = payload.new || {};
        const previo = estadosVistos.get(nuevo.id);
        if (previo && nuevo.status && previo !== nuevo.status) {
          toast(`${nuevo.code || 'Tu pedido'}: ${STATUS_LABEL[nuevo.status] || nuevo.status}`);
        }
        clearTimeout(timerVivo);
        timerVivo = setTimeout(sincronizarPedidos, 300);
      })
    .subscribe();
}

function silenciarPedidos() {
  usuarioVivo = null;
  if (canalPedidos) { try { sb.removeChannel(canalPedidos); } catch { /* ya estaba cerrado */ } }
  canalPedidos = null;
}

// Al volver a la pestaña, por si el navegador suspendió el canal en segundo plano.
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) sincronizarPedidos();
});

const PASOS = [
  ['pagado', 'Pagado'],
  ['en_preparacion', 'En preparación'],
  ['listo', 'Listo'],
  ['en_ruta', 'En ruta'],
  ['entregado', 'Entregado'],
];

async function abrirSeguimiento(orderId, cont) {
  if (!cont.hidden) { cont.hidden = true; return; }
  cont.hidden = false;
  cont.innerHTML = '<p class="small muted" style="margin:.5rem 0">Cargando…</p>';
  await pintarSeguimiento(orderId, cont);
}

/* ---- la cita de entrega, tal como quedó acordada ---- */
// "cita 2026-12-05 14:00" -> "entrega sábado 5 de diciembre de 2026, 2:00 p.m."
function notaBonita(n) {
  if (!n) return '';
  return String(n).replace(
    /·\s*cita\s+(\d{4})-(\d{2})-(\d{2})\s+(\d{2}):(\d{2})/i,
    (_m, y, mo, d, h, mi) => `· entrega ${citaDia(`${y}-${mo}-${d}`).toLowerCase()}, ${citaHora(`${h}:${mi}`)}`,
  );
}

function bloqueEntrega(t) {
  const e = t.entrega || {};
  const esRetiro = (e.tipo || t.fulfillment) === 'retiro';
  const lineas = [];
  if (e.fecha) lineas.push(['📅', citaDia(e.fecha)]);
  if (e.desde && e.hasta) lineas.push(['🕑', citaRango(e.desde, e.hasta)]);
  if (esRetiro) {
    if (e.punto) lineas.push(['📍', e.punto]);
  } else {
    const d = [t.ship_line1, t.ship_city].filter(Boolean).join(', ');
    if (d) lineas.push(['📍', d]);
  }
  const cuerpo = lineas.length
    ? lineas.map(([ic, tx]) => `<div class="cita-linea"><span class="cita-ic">${ic}</span><b>${esc(tx)}</b></div>`).join('')
    : '<div class="cita-linea muted">Todavía no hay fecha asignada.</div>';
  const sub = esRetiro && e.direccion ? `<div class="cita-sub">${esc(e.direccion)}</div>` : '';
  return `<div class="cita-box">
      <div class="cita-tit">${esRetiro ? 'Entrega acordada' : 'Entrega a domicilio'}</div>
      ${cuerpo}
      ${sub}
    </div>`;
}

async function pintarSeguimiento(orderId, cont) {
  const { data: t, error } = await sb.rpc('ts_my_order_tracking', { p_order_id: orderId });
  if (error) {
    cont.innerHTML = `<p class="small" style="color:var(--bad);margin:.5rem 0">${esc(errMessage(error))}</p>`;
    return;
  }

  // si se canceló o reembolsó no mostramos la barra de pasos normal
  const raro = ['cancelado', 'reembolsado'].includes(t.status);
  const eventos = t.events || [];

  // fecha alcanzada por cada paso
  const fecha = {
    pagado: t.paid_at, en_preparacion: t.preparing_at,
    listo: t.ready_at, en_ruta: (eventos.find((e) => e.to === 'en_ruta') || {}).at,
    entregado: t.delivered_at,
  };
  const hechos = PASOS.filter(([k]) => fecha[k]).map(([k]) => k);
  const actual = PASOS.findIndex(([k]) => k === t.status);

  const barra = raro ? '' : `
    <div class="track-bar">
      ${PASOS.map(([k, label], i) => {
        const done = fecha[k];
        const esActual = i === actual;
        return `<div class="track-step ${done ? 'done' : ''} ${esActual ? 'now' : ''}">
          <span class="dot"></span>
          <span class="lbl">${label}</span>
          <span class="when">${done ? fmtDate(done) : ''}</span>
        </div>`;
      }).join('')}
    </div>`;

  const listaEventos = eventos.length
    ? `<div class="track-log">${eventos.map((e) => `
        <div class="track-ev"><span class="small muted">${fmtDate(e.at)}</span>
        <span class="small">${esc(notaBonita(e.note) || (STATUS_LABEL[e.to] || e.to))}</span></div>`).join('')}</div>`
    : '';

  const entrega = bloqueEntrega(t);

  const pkgs = t.packages || [];
  const bloques = pkgs.length
    ? `<div class="small" style="margin:.4rem 0 .25rem">
         <b>${pkgs.length === 1 ? 'Tu pedido va en 1 paquete' : `Tu pedido va en ${pkgs.length} paquetes`}</b>
       </div>
       ${pkgs.map((p) => `
         <div class="pkg-row">
           <div class="row" style="justify-content:space-between;align-items:center;gap:.5rem">
             <span class="pkg-lbl">${esc(p.label || 'Bulto ' + p.seq)}</span>
             <span class="mono small muted">${esc(p.qr_code)}</span>
           </div>
           <div class="small" style="margin-top:.15rem">
             ${(p.items && p.items.length)
               ? p.items.map((i) => `${esc(i.name)} ×${i.qty}`).join(' · ')
               : '<span class="muted">Contenido por confirmar</span>'}
           </div>
         </div>`).join('')}`
    : '';

  cont.innerHTML = `
    <div class="row" style="justify-content:space-between;align-items:center;gap:.5rem;margin:.2rem 0 .5rem">
      <b class="small">Seguimiento</b>
      <button class="btn sm ghost" data-refresh="${orderId}" type="button">🔄 Actualizar</button>
    </div>
    ${barra}
    ${entrega}
    ${bloques}
    <div class="small" style="margin-top:.45rem"><b>Productos:</b> ${(t.items || []).map((i) => `${esc(i.name)} ×${i.qty}`).join(' · ')}</div>
    <div class="small"><b>Total:</b> ${money(t.total)}${Number(t.discount) > 0 ? ` (descuento ${money(t.discount)})` : ''}</div>
    ${listaEventos}`;

  cont.querySelector('[data-refresh]')?.addEventListener('click', async (ev) => {
    const b = ev.currentTarget;
    b.disabled = true; b.textContent = 'Actualizando…';
    await pintarSeguimiento(orderId, cont);
  });
}

/* seguimiento: abrir/cerrar */
document.addEventListener('click', async (e) => {
  const t = e.target.closest('[data-track]');
  if (!t) return;
  e.preventDefault();
  const card = t.closest('.order-card');
  const cont = card?.querySelector('.order-track');
  if (cont) {
    await abrirSeguimiento(t.dataset.track, cont);
    if (cont.hidden) abiertos.delete(t.dataset.track); else abiertos.add(t.dataset.track);
  }
});

/* volver a comprar: solo agrega lo que tiene stock */
document.addEventListener('click', async (e) => {
  const b = e.target.closest('[data-rebuy]');
  if (!b) return;
  e.preventDefault();
  b.disabled = true; b.textContent = 'Revisando…';
  try {
    const { data: t, error } = await sb.rpc('ts_my_order_tracking', { p_order_id: b.dataset.rebuy });
    if (error) throw error;
    const { addItem, clearCart } = await import('./cart.js');
    const disponibles = (t.items || []).filter((i) => i.product_id && i.active && Number(i.stock) >= Number(i.qty));
    clearCart();
    for (const i of disponibles) {
      addItem({ id: i.product_id, sku: i.sku, name: i.name, price: i.unit_price, qty: i.qty }, i.qty);
    }
    if (!disponibles.length) {
      toast('Esos productos no están disponibles ahora. Mirá el catálogo: hay otras opciones.', 'err');
      b.disabled = false; b.textContent = 'Volver a comprar';
      return;
    }
    toast(`Agregamos ${disponibles.length} producto(s) al carrito`);
    setTimeout(() => { location.href = 'carrito.html'; }, 800);
  } catch (err) {
    b.disabled = false; b.textContent = 'Volver a comprar';
    toast(errMessage(err), 'err');
  }
});

async function render() {
  await mountHeader({ active: 'account' });
  const user = await getUser();
  if (modoRecuperacion) {
    // estamos eligiendo contraseña nueva: no pisar ese formulario
    authView.hidden = false;
    accountView.hidden = true;
    return;
  }
  if (nuevoConfirmado && user) {
    // correo recién confirmado: pantalla "listo", todavía no la cuenta
    document.getElementById('authView').hidden = false;
    document.getElementById('accountView').hidden = true;
    mostrarConfirmado();
    return;
  }
  if (!user) {
    authView.hidden = false;
    accountView.hidden = true;
    silenciarPedidos();
    setMode('login');
    return;
  }
  authView.hidden = true;

  const profile = await getProfile();
  document.getElementById('whoami').textContent = user.email;

  // ── Cuenta de personal ────────────────────────────────────────────────
  // Los usuarios del sistema (admin, cajero, vendedor, bodega, transportista,
  // contador) NO tienen perfil de comprador: no ven pedidos, cupones, carrito
  // ni "mi cuenta". Se les manda a su panel.
  if (profile?.role && profile.role !== 'cliente') {
    return pintarPersonal(profile, user);
  }

  // es cliente: recién ahora se muestra el cascarón de comprador
  accountView.hidden = false;

  // vista de solo lectura
  const setTxt = (id, val) => { const el = document.getElementById(id); if (el) el.textContent = val || '—'; };
  setTxt('vName', profile?.full_name || user.user_metadata?.full_name);
  setTxt('vDui', profile?.dui);
  setTxt('vPhoneDisplay', profile?.phone ? `${profile.phone}${profile.phone_verified ? ' ✓' : ' (sin verificar)'}` : null);
  setTxt('vAddr', profile?.address);
  setTxt('vMail', user.email);

  // campos del formulario
  document.getElementById('pName').value = profile?.full_name || user.user_metadata?.full_name || '';
  document.getElementById('pDui').value = profile?.dui || '';
  document.getElementById('pPhoneEdit').value = profile?.phone || '';
  document.getElementById('pEmailView').value = user.email || '';
  // datos fiscales (opcionales, para CCF o factura)
  const fName = document.getElementById('fName');
  const fNit = document.getElementById('fNit');
  const fNrc = document.getElementById('fNrc');
  if (fName) fName.value = profile?.billing_name || '';
  if (fNit) fNit.value = profile?.nit || '';
  if (fNrc) fNrc.value = profile?.nrc || '';
  pintarEstadoFiscal(profile);
  await cargarDireccion(profile);
  await pintarBandeja();

  const st = document.getElementById('phoneStatus');
  // si ya está verificado no hace falta mostrar el formulario completo
  const waDone = document.getElementById('waDone');
  const waForm = document.getElementById('waForm');
  if (waDone && waForm) {
    waDone.hidden = !profile?.phone_verified;
    waForm.hidden = !!profile?.phone_verified;
  }
  if (profile?.phone_verified) {
    st.textContent = '✓ Número verificado';
    st.style.color = 'var(--ok, #4ec9a5)';
  } else {
    st.textContent = 'Sin verificar — no podrás comprar hasta confirmarlo';
    st.style.color = 'var(--bad, #f06b6b)';
  }
  if (profile?.phone) document.getElementById('vPhone').value = profile.phone;

  await renderCoupons();
  await renderReplacements();
  await renderIncidentsCliente();
  await renderOrders(user);
  escucharPedidos(user);
  pintarInvitacion();
}

/**
 * Vista de cuenta para el personal. No es un perfil de comprador: no hay
 * pedidos, cupones, direcciones ni carrito. Solo identidad, rol y accesos.
 */
function pintarPersonal(profile, user) {
  authView.hidden = true;
  accountView.hidden = false;

  const next = new URLSearchParams(location.search).get('next') || '';
  const destino = next && !/cuenta\.html/.test(next) ? next : 'admin.html';
  const rol = profile?.role || '';
  const nombre = profile?.full_name || user?.email || '';

  accountView.innerHTML = `
    <div class="panel" style="max-width:560px">
      <h2 style="margin-top:0">Cuenta de personal</h2>
      <p class="small muted" style="margin-top:-.3rem">
        <b>${esc(nombre)}</b> · ${esc(ROL_LABEL[rol] || rol)}
        ${user?.email ? `<br>${esc(user.email)}` : ''}
      </p>
      <p class="small">
        Esta cuenta opera el sistema, no compra en la tienda. Por eso no tiene perfil de
        comprador: sin carrito, sin pedidos propios y sin cupones de cliente.
      </p>
      <p class="small muted" id="pasoPanel">Te llevo a tu panel…</p>
      <div style="display:flex;gap:.5rem;flex-wrap:wrap;margin-top:.8rem">
        <a class="btn primary" href="${esc(destino)}">Ir al panel</a>
        <a class="btn sm ghost" href="pos.html">Punto de venta</a>
        <button class="btn sm ghost" id="staffOut" type="button">Cerrar sesión</button>
      </div>
    </div>`;

  document.getElementById('staffOut')?.addEventListener('click', async (e) => {
    e.currentTarget.disabled = true;
    try { await sb.auth.signOut(); } catch {}
    location.href = 'cuenta.html';
  });

  setTimeout(() => { location.href = destino; }, 900);
}

async function renderCoupons() {
  const { data } = await sb.rpc('ts_my_coupons');
  const list = data || [];
  let host = document.getElementById('myCoupons');
  if (!host) {
    host = document.createElement('div');
    host.id = 'myCoupons';
    document.getElementById('profileForm').after(host);
  }
  if (!list.length) { host.innerHTML = ''; return; }
  host.innerHTML = `<div class="panel" style="max-width:460px;margin-top:1rem;border-color:var(--accent,#6ea8fe)">
    <b style="font-size:.9rem">Tus cupones</b>
    ${list.map((c) => `<div class="row" style="justify-content:space-between;padding:.35rem 0">
      <div><div class="mono">${esc(c.code)}</div>
        <div class="small muted">${c.discount_type === 'percent' ? c.discount_value + '%' : money(c.discount_value)} · usos ${c.uses}/${c.max_uses}${c.ends_at ? ' · vence ' + fmtDate(c.ends_at) : ''}</div></div>
    </div>`).join('')}
  </div>`;
}

/* ---------- verificación de WhatsApp ---------- */
document.getElementById('vSend').addEventListener('click', async (e) => {
  const btn = e.currentTarget;
  const phone = document.getElementById('vPhone').value.trim();
  if (!phone) return toast('Escribe tu número', 'err');
  const original = btn.textContent;
  btn.disabled = true; btn.textContent = 'Enviando…';
  try {
    const { data, error } = await sb.rpc('ts_request_phone_code', { p_phone: phone });
    if (error) { toast(errMessage(error), 'err'); return; }
    document.getElementById('vCodeBox').hidden = false;
    const mode = document.getElementById('vMode');
    mode.textContent = data.mode === 'demo'
      ? `Modo prueba: tu código es ${data.demo_code}`
      : 'Te lo enviamos por WhatsApp';
    mode.style.color = data.mode === 'demo' ? 'var(--warn,#e3b341)' : 'var(--muted)';
    if (data.mode === 'demo') document.getElementById('vCode').value = data.demo_code;
    toast('Código generado');
  } catch (err) {
    toast(errMessage(err) || 'No se pudo enviar', 'err');
  } finally {
    btn.disabled = false; btn.textContent = original;
  }
});

/* ---------- después de verificar el teléfono: pagar o seguir mirando ---------- */
function itemsEnCarrito() {
  const n = Number(localStorage.getItem('ts.cart.count') || 0);
  if (n > 0) return n;
  try {
    return JSON.parse(localStorage.getItem('ts.cart') || '[]').reduce((s, i) => s + (i.qty || 1), 0);
  } catch {
    return 0;
  }
}

function showPostVerifyDialog(n) {
  const wrap = document.createElement('div');
  wrap.style.cssText =
    'position:fixed;inset:0;background:rgba(0,0,0,.62);display:flex;align-items:center;justify-content:center;padding:1rem;z-index:9999';
  wrap.innerHTML = `
    <div class="panel" style="max-width:440px;width:100%;text-align:left">
      <h3 style="margin:.1rem 0 .35rem">¡Gracias por registrarte!</h3>
      <p class="small muted" style="margin:0 0 .8rem">
        Nos alegra tenerte en TechStore. Tu descuento de bienvenida del
        <b>10%</b> se aplica solo en tu primera compra.
      </p>
      ${n > 0 ? `<p class="small" style="margin:0 0 .8rem">Tenés <b>${n} ${n === 1 ? 'artículo' : 'artículos'}</b> en tu carrito: podés usarlo ahora mismo.</p>` : ''}
      <div class="row" style="gap:.5rem;flex-wrap:wrap">
        ${n > 0 ? '<a class="btn" href="carrito.html" style="flex:1;min-width:140px;text-align:center">Ir a pagar</a>' : ''}
        <a class="btn ${n > 0 ? 'ghost' : ''}" href="index.html" style="flex:1;min-width:140px;text-align:center">
          ${n > 0 ? 'Seguir viendo' : 'Ver productos'}
        </a>
      </div>
    </div>`;
  document.body.appendChild(wrap);
}

document.getElementById('vConfirm').addEventListener('click', async (e) => {
  const btn = e.currentTarget;
  const code = document.getElementById('vCode').value.trim();
  if (!code) return toast('Escribe el código', 'err');
  btn.disabled = true;
  const { error } = await sb.rpc('ts_confirm_phone_code', { p_code: code });
  btn.disabled = false;
  if (error) return toast(errMessage(error), 'err');
  toast('¡WhatsApp verificado! Ya podés comprar.');
  await render();

  // si venía del checkout, devolverlo ahí para que no pierda el pedido
  let volverAlCheckout = false;
  try {
    volverAlCheckout = sessionStorage.getItem('ts_return') === 'checkout';
    if (volverAlCheckout) sessionStorage.removeItem('ts_return');
  } catch {}
  if (volverAlCheckout) {
    location.href = 'checkout.html?verificado=1';
    return;
  }

  // si había algo en el carrito se le ofrece pagar; si no, directo al catálogo
  const n = itemsEnCarrito();
  if (n > 0) showPostVerifyDialog(n);
  else location.href = 'index.html';
});

render().catch((err) => toast(errMessage(err), 'err'));

// mostrar el formulario de WhatsApp solo si el usuario quiere cambiar el número
document.addEventListener('click', (e) => {
  const a = e.target.closest('#waChange');
  if (!a) return;
  e.preventDefault();
  const done = document.getElementById('waDone');
  const form = document.getElementById('waForm');
  if (done) done.hidden = true;
  if (form) form.hidden = false;
  document.getElementById('vPhone')?.focus();
});

/* ---- eliminar mi cuenta ---- */
document.getElementById('delBtn')?.addEventListener('click', async () => {
  const btn = document.getElementById('delBtn');
  const pass = document.getElementById('delPass').value;
  const motivo = document.getElementById('delReason').value.trim();
  const conf = document.getElementById('delConfirm').value.trim().toUpperCase();

  if (!pass) return toast('Escribe tu contraseña', 'err');
  if (motivo.length < 5) return toast('Escribe el motivo (mínimo 5 caracteres)', 'err');
  if (conf !== 'ELIMINAR') return toast('Escribe ELIMINAR para confirmar', 'err');

  if (!confirm('¿Seguro que querés eliminar tu cuenta?\n\nSe borran tus datos y no vas a poder entrar más. Tus compras quedan solo como estadística.\n\nEsto NO se puede deshacer.')) return;

  btn.disabled = true; btn.textContent = 'Eliminando…';
  try {
    const user = await getUser();
    if (!user) throw new Error('Tu sesión expiró. Entrá de nuevo.');

    // 1) verificar contraseña de verdad
    const { error: authErr } = await sb.auth.signInWithPassword({ email: user.email, password: pass });
    if (authErr) throw new Error('Contraseña incorrecta: no se eliminó nada');

    // 2) borrar
    const { data, error } = await sb.rpc('ts_delete_my_account', { p_confirmacion: 'ELIMINAR', p_reason: motivo });
    if (error) throw error;

    await sb.auth.signOut().catch(() => {});
    alert('Tu cuenta fue eliminada.\n\nSe conservaron ' + (data?.pedidos_conservados || 0) + ' compra(s) sin tus datos personales. Gracias por haber comprado en TechStore.');
    location.href = 'index.html';
  } catch (e) {
    btn.disabled = false; btn.textContent = 'Eliminar mi cuenta definitivamente';
    toast(e.message || String(e), 'err');
  }
});

/* ---- atajos de entrada desde el checkout ---- */
document.addEventListener('DOMContentLoaded', () => {
  if (location.hash === '#datos') setTimeout(abrirEdicion, 600);
});
if (location.hash === '#datos') setTimeout(abrirEdicion, 800);

/* ---------- direccion estructurada (El Salvador) ---------- */
let SV = null;

async function cargarCatalogo() {
  if (SV) return SV;
  try {
    const r = await fetch('assets/data/el-salvador.json', { cache: 'force-cache' });
    SV = await r.json();
  } catch { SV = {}; }
  return SV;
}

const opt = (v) => `<option value="${esc(v)}">${esc(v)}</option>`;

async function cargarDireccion(profile) {
  const dept = document.getElementById('pDept');
  if (!dept) return;
  const data = await cargarCatalogo();

  dept.innerHTML = '<option value="">Departamento…</option>' +
    Object.keys(data).sort().map(opt).join('');

  const parts = profile?.address_parts || {};
  if (parts.departamento) {
    dept.value = parts.departamento;
    llenarMunicipios(parts.municipio);
    if (parts.municipio) llenarDistritos(parts.distrito);
  }
  document.getElementById('pColonia').value = parts.colonia || '';
  document.getElementById('pCalle').value = parts.calle || '';
  document.getElementById('pCasa').value = parts.casa || '';
  document.getElementById('pPoligono').value = parts.poligono || '';
}

function llenarMunicipios(sel) {
  const dept = document.getElementById('pDept').value;
  const mun = document.getElementById('pMun');
  const dist = document.getElementById('pDist');
  const data = SV || {};
  const lista = dept && data[dept] ? Object.keys(data[dept]).sort() : [];
  mun.innerHTML = '<option value="">Municipio…</option>' + lista.map(opt).join('');
  if (sel) mun.value = sel;
  dist.innerHTML = '<option value="">Distrito…</option>';
}

function llenarDistritos(sel) {
  const dept = document.getElementById('pDept').value;
  const mun = document.getElementById('pMun').value;
  const dist = document.getElementById('pDist');
  const lista = (SV?.[dept]?.[mun] || []).slice().sort();
  dist.innerHTML = '<option value="">Distrito…</option>' + lista.map(opt).join('');
  if (sel) dist.value = sel;
}

document.getElementById('pDept')?.addEventListener('change', () => llenarMunicipios());
document.getElementById('pMun')?.addEventListener('change', () => llenarDistritos());

function partesDireccion() {
  const g = (id) => (document.getElementById(id)?.value || '').trim();
  return {
    departamento: g('pDept'), municipio: g('pMun'), distrito: g('pDist'),
    colonia: g('pColonia'), calle: g('pCalle'), casa: g('pCasa'), poligono: g('pPoligono'),
  };
}

function textoDireccion(p) {
  const trozos = [];
  if (p.casa) trozos.push('Casa ' + p.casa);
  if (p.calle) trozos.push(p.calle);
  if (p.colonia) trozos.push(p.colonia);
  if (p.poligono) trozos.push(p.poligono);
  if (p.distrito) trozos.push(p.distrito);
  if (p.municipio) trozos.push(p.municipio);
  if (p.departamento) trozos.push(p.departamento);
  return trozos.filter(Boolean).join(', ');
}

/* ---------- invita a un amigo ---------- */
async function pintarInvitacion() {
  const card = document.getElementById('inviteCard');
  if (!card) return;
  try {
    const { data } = await sb.rpc('ts_my_referral');
    if (!data) return;
    document.getElementById('refCode').value = data.code || '';
    document.getElementById('refStats').textContent =
      `${data.exitosos} de ${data.limite_anual} referidos exitosos · te quedan ${data.disponibles} este año`;
    card.dataset.code = data.code || '';
  } catch { }
}

document.getElementById('refCopy')?.addEventListener('click', async () => {
  const code = document.getElementById('refCode')?.value || '';
  if (!code) return;
  try {
    await navigator.clipboard.writeText(code);
    toast('Código copiado');
  } catch {
    document.getElementById('refCode').select();
    toast('Copiá el código con Ctrl+C');
  }
});

document.getElementById('refShare')?.addEventListener('click', () => {
  const code = document.getElementById('refCode')?.value || '';
  if (!code) return;
  const txt = `Comprá en TechStore SV con mi código ${code} y llevate 10% de descuento en tu primera compra: ${location.origin + location.pathname.replace(/[^/]*$/, '')}`;
  window.open('https://wa.me/?text=' + encodeURIComponent(txt), '_blank');
});

setTimeout(pintarInvitacion, 1500);

/* ---------- productos en reemplazo ---------- */
const REPL_LABEL = {
  pendiente: 'Elegí día y hora',
  agendado: 'Agendado',
  en_preparacion: 'En preparación',
  entregado: 'Entregado',
  cancelado: 'Cancelado',
};

function fmtHora(t) { return String(t || '').slice(0, 5); }

function fmtDia(d) {
  if (!d) return '';
  const p = String(d).slice(0, 10).split('-').map(Number);
  if (p.length !== 3 || !p[0]) return String(d);
  return new Date(p[0], p[1] - 1, p[2])
    .toLocaleDateString('es-SV', { weekday: 'short', day: '2-digit', month: 'short' });
}

async function renderReplacements() {
  const card = document.getElementById('replCard');
  const box = document.getElementById('replList');
  if (!card || !box) return;

  const { data, error } = await sb.rpc('ts_my_replacements');
  const list = Array.isArray(data) ? data : [];
  if (error || !list.length) { card.hidden = true; return; }

  card.hidden = false;
  box.innerHTML = list.map((r) => {
    const cita = r.slot_date
      ? `<p class="repl-cita">📅 ${fmtDia(r.slot_date)} - ${fmtHora(r.slot_start)} a ${fmtHora(r.slot_end)}${r.point_name ? ' - ' + esc(r.point_name) : ''}</p>`
      : '';
    const listo = r.status === 'en_preparacion'
      ? '<p class="repl-cita">Listo: podes pasar a retirarlo.</p>' : '';
    const entregado = r.status === 'entregado'
      ? '<p class="repl-cita">Entregado. Gracias.</p>' : '';
    const puedeAgendar = r.status === 'pendiente' || r.status === 'agendado';
    return `<div class="repl-item">
      <div class="repl-head">
        <strong>${esc(r.product_name || 'Producto')}</strong>
        <span class="repl-badge">${esc(REPL_LABEL[r.status] || r.status)}</span>
      </div>
      <p class="muted small" style="margin:.15rem 0 .5rem">
        Pedido ${esc(r.order_code)}${r.qty > 1 ? ' - ' + r.qty + ' unidades' : ''}
      </p>
      ${cita}${listo}${entregado}
      ${puedeAgendar ? `<a class="btn primary block" style="margin-top:.7rem" href="reemplazo.html?id=${encodeURIComponent(r.id)}">${r.status === 'agendado' ? 'Cambiar día y hora' : 'Elegir día y hora'} →</a>` : ''}
    </div>`;
  }).join('');
}

/* ---------- casos de daño del cliente ---------- */
const INC_LABEL = {
  reportado: 'Estamos revisando', esperando_datos: 'Estamos revisando',
  necesita_datos: 'Estamos revisando', autorizado: 'Preparando tu opción',
  notificado: 'Esperamos tu respuesta', decidido: 'Recibido',
  resuelto: 'Resuelto', esperando_stock: 'Esperando que llegue',
  anulado: 'Cerrado', vence: 'Vencido',
};

function incFecha(iso) {
  if (!iso) return '';
  return new Date(iso).toLocaleDateString('es-SV', { weekday: 'short', day: '2-digit', month: 'short' });
}

async function renderIncidentsCliente() {
  const card = document.getElementById('incCard');
  const box = document.getElementById('incList');
  if (!card || !box) return;

  let casos = [];
  try {
    const { data, error } = await sb.rpc('ts_my_incidents');
    if (error) throw error;
    casos = Array.isArray(data) ? data : [];
  } catch { casos = []; }

  const abiertos = casos.filter((c) => !['resuelto', 'anulado'].includes(c.status));
  if (!abiertos.length) { card.hidden = true; return; }

  card.hidden = false;
  box.innerHTML = abiertos.map((c) => {
    const puedeElegir = c.status === 'notificado';
    const opts = (c.options?.options || []);
    return `<div class="inc-caso" data-id="${c.id}" style="border:1px solid #e3e6ee;border-radius:10px;padding:.85rem;margin-bottom:.7rem">
      <div class="row" style="justify-content:space-between;gap:.5rem;flex-wrap:wrap">
        <div>
          <div style="font-weight:800">${esc(c.product_name || 'Producto')}</div>
          <div class="small muted">Pedido ${esc(c.order_code)} · ${esc(INC_LABEL[c.status] || c.status)}</div>
        </div>
        ${c.expires_at ? `<span class="small muted">Respondé antes del ${incFecha(c.expires_at)}</span>` : ''}
      </div>
      ${puedeElegir ? `<div class="small" style="margin:.6rem 0 .4rem">¿Qué preferís hacer?</div>
        ${opts.map((o) => `
          <button class="btn" data-inc-op="${esc(o.action)}" data-inc-id="${c.id}"
            style="width:100%;text-align:left;margin-bottom:.45rem;padding:.7rem;white-space:normal;line-height:1.35">
            <b>${esc(o.label)}</b>
            ${o.detalle ? `<div class="small muted" style="margin-top:.2rem">${esc(o.detalle)}</div>` : ''}
          </button>`).join('')}`
      : c.customer_action ? `<div class="small" style="margin-top:.45rem">Elegiste: <b>${esc(c.customer_action)}</b>${c.compensation_mode ? ' · ' + esc(c.compensation_mode) : ''}</div>` : ''}
      ${c.status === 'esperando_stock' ? `<div class="small muted" style="margin-top:.4rem">Te avisamos en cuanto entre el producto.</div>` : ''}
      ${c.status === 'resuelto' ? `<div class="small" style="margin-top:.4rem;color:#0a6b45">Listo, este caso quedó cerrado.</div>` : ''}
      <button class="btn sm ghost" data-inc-chat-c="${c.id}" type="button" style="margin-top:.5rem">Escribir al equipo</button>
      <div id="chat-${c.id}" hidden style="margin-top:.6rem"></div>
    </div>`;
  }).join('');

  box.querySelectorAll('[data-inc-op]').forEach((b) => {
    b.onclick = async () => {
      const action = b.dataset.incOp;
      const id = b.dataset.incId;
      let pago = null;
      if (action === 'descuento') {
        pago = await preguntarPago();
        if (!pago) return;
      }
      b.disabled = true;
      const { error } = await sb.rpc('ts_incident_decide', { p_id: id, p_action: action, p_pago: pago });
      b.disabled = false;
      if (error) return toast(errMessage(error), 'err');
      toast('Registrado. Gracias por avisarnos.');
      renderIncidentsCliente();
    };
  });

  box.querySelectorAll('[data-inc-chat-c]').forEach((b) => {
    b.onclick = () => abrirChatCliente(b.dataset.incChatC, b);
  });
}

function preguntarPago() {
  return new Promise((res) => {
    const d = document.createElement('div');
    d.style.cssText = 'position:fixed;inset:0;background:rgba(0,0,0,.45);display:flex;align-items:center;'
      + 'justify-content:center;z-index:9999;padding:1rem';
    d.innerHTML = `<div style="background:#fff;border-radius:12px;padding:1.1rem;max-width:360px;width:100%">
      <div style="font-weight:800;margin-bottom:.4rem">¿Cómo querés recibir el descuento?</div>
      <div class="small muted" style="margin-bottom:.8rem">Elegí una forma y te confirmamos.</div>
      <button class="btn" data-p="efectivo" style="width:100%;margin-bottom:.45rem;text-align:left">Efectivo al recibir</button>
      <button class="btn" data-p="transferencia" style="width:100%;margin-bottom:.45rem;text-align:left">Transferencia</button>
      <button class="btn" data-p="cupon" style="width:100%;margin-bottom:.45rem;text-align:left">Cupón para otra compra</button>
      <button class="btn ghost" data-p="" style="width:100%">Cancelar</button>
    </div>`;
    d.querySelectorAll('[data-p]').forEach((b) => {
      b.onclick = () => { document.body.removeChild(d); res(b.dataset.p || null); };
    });
    document.body.appendChild(d);
  });
}

async function abrirChatCliente(id, btn) {
  const box = document.getElementById('chat-' + id);
  if (!box) return;
  if (!box.hidden) { box.hidden = true; return; }
  box.hidden = false;
  box.innerHTML = '<div class="small muted">Cargando…</div>';

  const pintar = (msgs) => {
    box.innerHTML = `<div style="max-height:220px;overflow-y:auto;background:#f7f8fb;border-radius:8px;padding:.6rem">
      ${(msgs || []).map((m) => `<div class="small" style="margin-bottom:.4rem">
        <b>${m.role === 'cliente' ? 'Vos' : 'TechStore'}:</b> ${esc(m.body)}</div>`).join('')
        || '<div class="small muted">Todavía no hay mensajes.</div>'}
      </div>
      <div class="row" style="gap:.4rem;margin-top:.45rem">
        <input id="ct-${id}" placeholder="Escribí tu mensaje" style="flex:1;min-width:0">
        <button class="btn sm primary" data-enviar="${id}">Enviar</button>
      </div>`;
    const inp = document.getElementById('ct-' + id);
    inp.addEventListener('keydown', (e) => { if (e.key === 'Enter') enviar(); });
    box.querySelector('[data-enviar]').onclick = enviar;
    async function enviar() {
      const t = inp.value.trim();
      if (!t) return;
      const { data, error } = await sb.rpc('ts_incident_chat', { p_id: id, p_body: t });
      if (error) return toast(errMessage(error), 'err');
      pintar(Array.isArray(data) ? data : []);
    }
  };

  const { data, error } = await sb.rpc('ts_incident_chat', { p_id: id });
  if (error) return toast(errMessage(error), 'err');
  pintar(Array.isArray(data) ? data : []);
}
