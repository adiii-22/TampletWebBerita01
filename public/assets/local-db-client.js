(function (global) {
  var SESSION_KEY = 'mip_local_session';

  function getStoredSession() {
    try {
      var raw = localStorage.getItem(SESSION_KEY);
      return raw ? JSON.parse(raw) : null;
    } catch (e) {
      return null;
    }
  }

  function setStoredSession(session) {
    try {
      if (session) localStorage.setItem(SESSION_KEY, JSON.stringify(session));
      else localStorage.removeItem(SESSION_KEY);
    } catch (e) {}
  }

  function authHeaders() {
    var s = getStoredSession();
    var h = { 'Content-Type': 'application/json' };
    if (s && s.access_token) h['Authorization'] = 'Bearer ' + s.access_token;
    return h;
  }

  function createQueryBuilder(table) {
    var state = {
      table: table,
      action: 'select',
      selectCols: '*',
      payload: null,
      filters: [],
      orders: [],
      limitVal: null
    };

    function exec() {
      return fetch('/local-api/db', {
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify(state)
      })
        .then(function (resp) { return resp.json(); })
        .catch(function (err) {
          return { data: null, error: { message: err && err.message ? err.message : 'Network error' } };
        });
    }

    var builder = {
      select: function (cols) {
        if (cols) state.selectCols = cols;
        return builder;
      },
      insert: function (rows) {
        state.action = 'insert';
        state.payload = rows;
        return builder;
      },
      update: function (patch) {
        state.action = 'update';
        state.payload = patch;
        return builder;
      },
      upsert: function (rows) {
        state.action = 'upsert';
        state.payload = rows;
        return builder;
      },
      delete: function () {
        state.action = 'delete';
        return builder;
      },
      eq: function (col, val) {
        state.filters.push({ col: col, op: 'eq', val: val });
        return builder;
      },
      order: function (col, opts) {
        state.orders.push({ col: col, ascending: !opts || opts.ascending !== false });
        return builder;
      },
      limit: function (n) {
        state.limitVal = n;
        return builder;
      },
      then: function (onFulfilled, onRejected) {
        return exec().then(onFulfilled, onRejected);
      },
      catch: function (onRejected) {
        return exec().catch(onRejected);
      }
    };
    return builder;
  }

  function createClient() {
    return {
      auth: {
        getSession: async function () {
          var s = getStoredSession();
          if (!s || !s.access_token) return { data: { session: null }, error: null };
          try {
            var resp = await fetch('/local-api/auth/session', {
              headers: { Authorization: 'Bearer ' + s.access_token }
            });
            var json = await resp.json();
            if (!resp.ok || !json.session) {
              setStoredSession(null);
              return { data: { session: null }, error: null };
            }
            setStoredSession(json.session);
            return { data: { session: json.session }, error: null };
          } catch (e) {
            return { data: { session: s }, error: null };
          }
        },
        getUser: async function () {
          var res = await this.getSession();
          return {
            data: { user: res.data && res.data.session ? res.data.session.user : null },
            error: null
          };
        },
        refreshSession: async function () {
          return this.getSession();
        },
        signInWithPassword: async function (creds) {
          try {
            var resp = await fetch('/local-api/auth/login', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify(creds || {})
            });
            var json = await resp.json();
            if (!resp.ok || json.error) {
              return { data: { session: null, user: null }, error: json.error || { message: 'Login gagal' } };
            }
            setStoredSession(json.session);
            return { data: { session: json.session, user: json.session.user }, error: null };
          } catch (e) {
            return { data: { session: null, user: null }, error: { message: 'Gagal terhubung ke server lokal' } };
          }
        },
        signOut: async function () {
          var s = getStoredSession();
          setStoredSession(null);
          if (s && s.access_token) {
            fetch('/local-api/auth/logout', {
              method: 'POST',
              headers: { Authorization: 'Bearer ' + s.access_token }
            }).catch(function () {});
          }
          return { error: null };
        }
      },
      from: function (table) {
        return createQueryBuilder(table);
      },
      storage: {
        from: function (bucket) {
          return {
            upload: async function (filePath, fileOrBlob) {
              try {
                var s = getStoredSession();
                var headers = { 'Content-Type': (fileOrBlob && fileOrBlob.type) || 'application/octet-stream' };
                if (s && s.access_token) headers['Authorization'] = 'Bearer ' + s.access_token;
                var resp = await fetch('/local-api/storage/upload?bucket=' + encodeURIComponent(bucket || 'article-images') + '&path=' + encodeURIComponent(filePath), {
                  method: 'POST',
                  headers: headers,
                  body: fileOrBlob
                });
                var json = await resp.json();
                if (!resp.ok || json.error) {
                  return { data: null, error: json.error || { message: 'Upload gagal' } };
                }
                return { data: { path: json.path }, error: null };
              } catch (e) {
                return { data: null, error: { message: e && e.message ? e.message : 'Upload error' } };
              }
            },
            getPublicUrl: function (filePath) {
              var clean = String(filePath || '').replace(/^\/+/, '');
              return { data: { publicUrl: '/uploads/local/' + clean } };
            }
          };
        }
      }
    };
  }

  global.supabase = { createClient: createClient };
})(window);
