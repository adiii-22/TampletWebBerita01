(function (global) {
  var SESSION_KEY = 'mip_local_session';
  var TABLE_PREFIX = 'twb01_';
  var STORAGE_BUCKET = 'twb01-media';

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

  function localAuthHeaders() {
    var s = getStoredSession();
    var h = { 'Content-Type': 'application/json' };
    if (s && s.access_token) h['Authorization'] = 'Bearer ' + s.access_token;
    return h;
  }

  function mapTableName(table, prefix) {
    if (!prefix) return table;
    if (String(table).indexOf(prefix) === 0) return table;
    return prefix + table;
  }

  function createLocalQueryBuilder(table) {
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
        headers: localAuthHeaders(),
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

  function createSupabaseQueryBuilder(baseUrl, anonKey, prefix, table) {
    var state = {
      table: table,
      action: 'select',
      selectCols: '*',
      payload: null,
      filters: [],
      orders: [],
      limitVal: null
    };

    function execSupabase() {
      var remoteTable = mapTableName(state.table, prefix);
      var params = [];
      if (state.selectCols) params.push('select=' + encodeURIComponent(state.selectCols));
      state.filters.forEach(function (f) {
        if (f.op === 'eq') params.push(encodeURIComponent(f.col) + '=eq.' + encodeURIComponent(String(f.val)));
      });
      if (state.orders.length > 0) {
        params.push('order=' + state.orders.map(function (o) {
          return encodeURIComponent(o.col) + '.' + (o.ascending ? 'asc' : 'desc');
        }).join(','));
      }
      if (typeof state.limitVal === 'number' && state.limitVal > 0) {
        params.push('limit=' + state.limitVal);
      }

      var s = getStoredSession();
      var token = (s && s.is_supabase && s.access_token) ? s.access_token : anonKey;
      var headers = {
        apikey: anonKey,
        Authorization: 'Bearer ' + token,
        'Content-Type': 'application/json',
        Prefer: 'return=representation'
      };
      var method = 'GET';
      var body = undefined;
      if (state.action === 'insert') {
        method = 'POST';
        body = JSON.stringify(state.payload);
      } else if (state.action === 'upsert') {
        method = 'POST';
        headers.Prefer = 'resolution=merge-duplicates,return=representation';
        body = JSON.stringify(state.payload);
      } else if (state.action === 'update') {
        method = 'PATCH';
        body = JSON.stringify(state.payload);
      } else if (state.action === 'delete') {
        method = 'DELETE';
      }

      var endpoint = baseUrl.replace(/\/+$/, '') + '/rest/v1/' + encodeURIComponent(remoteTable) + (params.length ? '?' + params.join('&') : '');
      return fetch(endpoint, { method: method, headers: headers, body: body })
        .then(function (resp) {
          return resp.json().catch(function () { return null; }).then(function (json) {
            if (!resp.ok) {
              // Fallback to local-api if Supabase table not migrated yet
              if (state.action === 'select' && (resp.status === 404 || (json && (json.code === 'PGRST205' || json.code === '42P01')))) {
                return fetch('/local-api/db', {
                  method: 'POST',
                  headers: localAuthHeaders(),
                  body: JSON.stringify(state)
                }).then(function (r) { return r.json(); });
              }
              return { data: null, error: { message: (json && json.message) || ('HTTP ' + resp.status) } };
            }
            return { data: Array.isArray(json) ? json : (json ? [json] : []), error: null };
          });
        })
        .catch(function () {
          return fetch('/local-api/db', {
            method: 'POST',
            headers: localAuthHeaders(),
            body: JSON.stringify(state)
          }).then(function (r) { return r.json(); }).catch(function (err) {
            return { data: null, error: { message: err && err.message ? err.message : 'Network error' } };
          });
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
        return execSupabase().then(onFulfilled, onRejected);
      },
      catch: function (onRejected) {
        return execSupabase().catch(onRejected);
      }
    };
    return builder;
  }

  function createClient(url, anonKey) {
    var cfg = global.SUARA_RAKYAT_SUPABASE || {};
    var isRemote = typeof url === 'string' && /^https:\/\//i.test(url);
    var prefix = typeof cfg.tablePrefix === 'string' ? cfg.tablePrefix : TABLE_PREFIX;
    var bucketName = typeof cfg.storageBucket === 'string' && cfg.storageBucket ? cfg.storageBucket : STORAGE_BUCKET;

    return {
      auth: {
        getSession: async function () {
          var s = getStoredSession();
          if (!s || !s.access_token) return { data: { session: null }, error: null };
          if (isRemote && s.is_supabase) {
            try {
              var uResp = await fetch(url.replace(/\/+$/, '') + '/auth/v1/user', {
                headers: { apikey: anonKey, Authorization: 'Bearer ' + s.access_token }
              });
              if (uResp.ok) return { data: { session: s }, error: null };
              setStoredSession(null);
              return { data: { session: null }, error: null };
            } catch (e) {
              return { data: { session: s }, error: null };
            }
          }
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
          if (isRemote) {
            try {
              var sbResp = await fetch(url.replace(/\/+$/, '') + '/auth/v1/token?grant_type=password', {
                method: 'POST',
                headers: { apikey: anonKey, 'Content-Type': 'application/json' },
                body: JSON.stringify({ email: (creds && creds.email) || '', password: (creds && creds.password) || '' })
              });
              var sbJson = await sbResp.json();
              if (sbResp.ok && sbJson && sbJson.access_token) {
                var sbSession = { access_token: sbJson.access_token, user: sbJson.user, is_supabase: true };
                setStoredSession(sbSession);
                return { data: { session: sbSession, user: sbJson.user }, error: null };
              }
            } catch (e) {}
          }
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
            return { data: { session: null, user: null }, error: { message: 'Gagal terhubung ke server' } };
          }
        },
        signOut: async function () {
          var s = getStoredSession();
          setStoredSession(null);
          if (s && s.access_token) {
            if (isRemote && s.is_supabase) {
              fetch(url.replace(/\/+$/, '') + '/auth/v1/logout', {
                method: 'POST',
                headers: { apikey: anonKey, Authorization: 'Bearer ' + s.access_token }
              }).catch(function () {});
            } else {
              fetch('/local-api/auth/logout', {
                method: 'POST',
                headers: { Authorization: 'Bearer ' + s.access_token }
              }).catch(function () {});
            }
          }
          return { error: null };
        }
      },
      from: function (table) {
        if (isRemote) return createSupabaseQueryBuilder(url, anonKey, prefix, table);
        return createLocalQueryBuilder(table);
      },
      storage: {
        from: function (bucket) {
          var targetBucket = isRemote ? bucketName : (bucket || 'article-images');
          return {
            upload: async function (filePath, fileOrBlob) {
              var s = getStoredSession();
              if (isRemote && s && s.is_supabase) {
                try {
                  var cleanPath = String(filePath || '').replace(/^\/+/, '');
                  var upResp = await fetch(url.replace(/\/+$/, '') + '/storage/v1/object/' + encodeURIComponent(targetBucket) + '/' + cleanPath, {
                    method: 'POST',
                    headers: {
                      apikey: anonKey,
                      Authorization: 'Bearer ' + s.access_token,
                      'Content-Type': (fileOrBlob && fileOrBlob.type) || 'application/octet-stream',
                      'x-upsert': 'true'
                    },
                    body: fileOrBlob
                  });
                  if (upResp.ok) return { data: { path: cleanPath }, error: null };
                } catch (e) {}
              }
              try {
                var headers = { 'Content-Type': (fileOrBlob && fileOrBlob.type) || 'application/octet-stream' };
                if (s && s.access_token) headers['Authorization'] = 'Bearer ' + s.access_token;
                var resp = await fetch('/local-api/storage/upload?bucket=' + encodeURIComponent(targetBucket) + '&path=' + encodeURIComponent(filePath), {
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
              if (isRemote) {
                return { data: { publicUrl: url.replace(/\/+$/, '') + '/storage/v1/object/public/' + encodeURIComponent(targetBucket) + '/' + clean } };
              }
              return { data: { publicUrl: '/uploads/local/' + clean } };
            }
          };
        }
      }
    };
  }

  global.supabase = { createClient: createClient };
})(window);
