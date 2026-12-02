(function (global) {
  var SESSION_KEY = 'mip_supabase_session';
  var DEFAULT_PREFIX = 'twb01_';
  var DEFAULT_BUCKET = 'twb01-media';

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

  function mapTableName(table, prefix) {
    if (!prefix) return table;
    if (String(table).indexOf(prefix) === 0) return table;
    return prefix + table;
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

    function exec() {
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
      var token = (s && s.access_token) ? s.access_token : anonKey;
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
              return { data: null, error: { message: (json && json.message) || ('HTTP ' + resp.status) } };
            }
            return { data: Array.isArray(json) ? json : (json ? [json] : []), error: null };
          });
        })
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

  function createClient(url, anonKey) {
    var cfg = global.SUARA_RAKYAT_SUPABASE || {};
    var baseUrl = (url || cfg.url || '').replace(/\/+$/, '');
    var key = anonKey || cfg.anonKey || '';
    var prefix = typeof cfg.tablePrefix === 'string' ? cfg.tablePrefix : DEFAULT_PREFIX;
    var bucketName = typeof cfg.storageBucket === 'string' && cfg.storageBucket ? cfg.storageBucket : DEFAULT_BUCKET;

    return {
      auth: {
        getSession: async function () {
          var s = getStoredSession();
          if (!s || !s.access_token) return { data: { session: null }, error: null };
          try {
            var uResp = await fetch(baseUrl + '/auth/v1/user', {
              headers: { apikey: key, Authorization: 'Bearer ' + s.access_token }
            });
            if (uResp.ok) return { data: { session: s }, error: null };
            setStoredSession(null);
            return { data: { session: null }, error: null };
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
          var s = getStoredSession();
          if (!s || !s.refresh_token) return this.getSession();
          try {
            var rResp = await fetch(baseUrl + '/auth/v1/token?grant_type=refresh_token', {
              method: 'POST',
              headers: { apikey: key, 'Content-Type': 'application/json' },
              body: JSON.stringify({ refresh_token: s.refresh_token })
            });
            var rJson = await rResp.json();
            if (rResp.ok && rJson && rJson.access_token) {
              var nextSession = { access_token: rJson.access_token, refresh_token: rJson.refresh_token || s.refresh_token, user: rJson.user || s.user };
              setStoredSession(nextSession);
              return { data: { session: nextSession, user: nextSession.user }, error: null };
            }
          } catch (e) {}
          return this.getSession();
        },
        signInWithPassword: async function (creds) {
          try {
            var sbResp = await fetch(baseUrl + '/auth/v1/token?grant_type=password', {
              method: 'POST',
              headers: { apikey: key, 'Content-Type': 'application/json' },
              body: JSON.stringify({ email: (creds && creds.email) || '', password: (creds && creds.password) || '' })
            });
            var sbJson = await sbResp.json();
            if (!sbResp.ok || !sbJson || !sbJson.access_token) {
              return { data: { session: null, user: null }, error: { message: (sbJson && (sbJson.error_description || sbJson.msg || sbJson.message)) || 'Login gagal' } };
            }
            var sbSession = { access_token: sbJson.access_token, refresh_token: sbJson.refresh_token || '', user: sbJson.user };
            setStoredSession(sbSession);
            return { data: { session: sbSession, user: sbJson.user }, error: null };
          } catch (e) {
            return { data: { session: null, user: null }, error: { message: 'Gagal terhubung ke Supabase Auth' } };
          }
        },
        signOut: async function () {
          var s = getStoredSession();
          setStoredSession(null);
          if (s && s.access_token) {
            fetch(baseUrl + '/auth/v1/logout', {
              method: 'POST',
              headers: { apikey: key, Authorization: 'Bearer ' + s.access_token }
            }).catch(function () {});
          }
          return { error: null };
        }
      },
      from: function (table) {
        return createSupabaseQueryBuilder(baseUrl, key, prefix, table);
      },
      storage: {
        from: function () {
          return {
            upload: async function (filePath, fileOrBlob) {
              var s = getStoredSession();
              var token = (s && s.access_token) ? s.access_token : key;
              try {
                var cleanPath = String(filePath || '').replace(/^\/+/, '');
                var upResp = await fetch(baseUrl + '/storage/v1/object/' + encodeURIComponent(bucketName) + '/' + cleanPath, {
                  method: 'POST',
                  headers: {
                    apikey: key,
                    Authorization: 'Bearer ' + token,
                    'Content-Type': (fileOrBlob && fileOrBlob.type) || 'application/octet-stream',
                    'x-upsert': 'true'
                  },
                  body: fileOrBlob
                });
                if (!upResp.ok) {
                  var errJson = await upResp.json().catch(function () { return {}; });
                  return { data: null, error: { message: errJson.message || errJson.error || ('Upload gagal (HTTP ' + upResp.status + ')') } };
                }
                return { data: { path: cleanPath }, error: null };
              } catch (e) {
                return { data: null, error: { message: e && e.message ? e.message : 'Upload error' } };
              }
            },
            getPublicUrl: function (filePath) {
              var clean = String(filePath || '').replace(/^\/+/, '');
              return { data: { publicUrl: baseUrl + '/storage/v1/object/public/' + encodeURIComponent(bucketName) + '/' + clean } };
            }
          };
        }
      }
    };
  }

  global.supabase = { createClient: createClient };
})(window);
