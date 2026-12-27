// MAIN world. Only the isolated script can receive a reply or operate the editor.
(() => {
  'use strict';
  const origin = 'https://web.whatsapp.com';
  const Native = window.Notification;
  if (location.origin !== origin || !Native) return;

  // Pass local pixels to the worker, never a URL it would fetch over the network.
  async function localIcon(value) {
    if (!value) return '';
    const icon = new URL(value, location.href).href;
    if (icon.startsWith('data:image/')) return icon;
    let img;
    if (icon.startsWith('blob:' + origin + '/')) {
      img = new Image();
      img.src = icon;
      await img.decode();
    } else {
      img = Array.from(document.images).find(el => el.currentSrc === icon && el.complete);
    }
    if (!img?.naturalWidth) return '';
    const canvas = document.createElement('canvas');
    canvas.width = img.naturalWidth;
    canvas.height = img.naturalHeight;
    canvas.getContext('2d').drawImage(img, 0, 0);
    return canvas.toDataURL();
  }

  // A separate return port per notification keeps clicks bound to the actual
  // callback. There is no public window message that can request a send.
  function forward(title, options, onEvent, fallback, registration = false) {
    const { port1: port, port2 } = new MessageChannel();
    let state = 'pending';
    const timer = setTimeout(fail, 1500);
    function disconnect() {
      clearTimeout(timer);
      state = 'closed';
      port.postMessage('close');
      port.close();
    }
    function fail() {
      if (state !== 'pending') return;
      disconnect();
      fallback();
    }
    function close() {
      if (state === 'closed') return;
      disconnect();
      onEvent('close');
    }
    port.onmessage = ({ data }) => {
      if (data === 'fallback') return fail();
      if (data === 'close') return close();
      if (data === 'show' && state === 'pending') {
        clearTimeout(timer);
        state = 'shown';
        onEvent('show');
      } else if (data === 'open' && state === 'shown') {
        // onclick may synchronously call close(). Acknowledge only after it runs.
        state = 'closed';
        onEvent('click');
        port.postMessage('opened');
        port.close();
        onEvent('close');
      }
    };
    localIcon(options.icon).catch(() => '').then(local => {
      if (state !== 'pending') return;
      window.postMessage({
        type: 'wa-reply:show', title: String(title), body: String(options.body ?? ''),
        tag: String(options.tag ?? ''), icon: local, registration
      }, origin, [port2]);
    }).catch(fail);
    return close;
  }

  // Proxy preserves the live permission getter, requestPermission, maxActions
  // and the native prototype. Use a real EventTarget for once/remove/signal.
  window.Notification = new Proxy(Native, {
    construct(Target, args, newTarget) {
      if (Native.permission !== 'granted' || !args.length) return Reflect.construct(Target, args, newTarget);
      const [title, raw] = args;
      const options = raw ?? {};
      const wrapper = Object.setPrototypeOf(new EventTarget(), newTarget.prototype);
      const events = ['show', 'click', 'error', 'close'];
      for (const type of events) {
        let handler = null;
        Object.defineProperty(wrapper, 'on' + type, {
          get: () => handler,
          set(fn) {
            if (handler) wrapper.removeEventListener(type, handler);
            handler = typeof fn === 'function' ? fn : null;
            if (handler) wrapper.addEventListener(type, handler);
          }
        });
      }
      const fields = {
        title: String(title), body: '', icon: '', tag: '', lang: '', dir: 'auto', data: null,
        timestamp: Date.now(), silent: null, requireInteraction: false, vibrate: [],
        actions: [], image: '', badge: '', renotify: false
      };
      for (const [key, value] of Object.entries(fields)) {
        Object.defineProperty(wrapper, key, { value: key === 'title' ? value : options[key] ?? value });
      }
      function emit(type) {
        wrapper.dispatchEvent(type === 'click' ? new MouseEvent(type) : new Event(type));
      }
      let native;
      const close = forward(title, options, emit, () => {
        try {
          native = new Native(...args);
          for (const type of events) native.addEventListener(type, () => emit(type));
        } catch { emit('error'); }
      });
      wrapper.close = () => native ? native.close() : close();
      return wrapper;
    }
  });

  const proto = window.ServiceWorkerRegistration?.prototype;
  if (proto?.showNotification) {
    const show = proto.showNotification;
    proto.showNotification = function (title, options) {
      if (Native.permission !== 'granted') return show.apply(this, arguments);
      return new Promise((resolve, reject) => {
        forward(title, options ?? {}, type => {
          if (type === 'show') resolve();
        }, () => show.call(this, title, options).then(resolve, reject), true);
      });
    };
  }
})();
