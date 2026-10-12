/**
 * 70_main.js — điểm vào Web App.
 *   GET  ?a=ping|pub|snap&c=<MALOP-MADOC>&v=<ver>                    (đọc công khai)
 *   POST text/plain {"api":1,"app":"2.1.0","a":"<action>","t":"<token?>","p":{…}}
 *   Phản hồi: {"ok":true,"d":{…},"sv":<seq>,"nt":"<token mới>"} · {"ok":true,"nm":true} · {"ok":false,"err":{code,msg,retry}}
 * Apps Script không đặt được mã HTTP → lỗi luôn nằm trong body.
 */

var AUTHED_ACTIONS = ['auth.changePin', 'teacher.pull', 'teacher.shared', 'teacher.linkSlips', 'batch', 'admin.pull', 'admin.upsert',
  'admin.delete', 'admin.importStudents', 'admin.genCodes', 'admin.rotateClassKey', 'admin.resetPin', 'admin.rebuild',
  'admin.health', 'admin.makeViews'];

function doGet(e) {
  return respond_(handleGet_(e));
}

function doPost(e) {
  return respond_(handlePost_(e));
}

function respond_(out) {
  var text = typeof out === 'string' ? out : JSON.stringify(out);
  return ContentService.createTextOutput(text).setMimeType(ContentService.MimeType.JSON);
}

function okOut_(res, me) {
  var nt = me && me.nt ? me.nt : null;
  if (res && res.nm === true) {
    var o1 = { ok: true, nm: true };
    if (nt) o1.nt = nt;
    return o1;
  }
  var sv = seqNow_();
  if (res && typeof res.raw === 'string') {
    return '{"ok":true,"d":' + res.raw + ',"sv":' + sv + (nt ? ',"nt":' + JSON.stringify(nt) : '') + '}';
  }
  var o = { ok: true, d: res === undefined || res === null ? {} : res, sv: sv };
  if (nt) o.nt = nt;
  return o;
}

function errOut_(ex, where) {
  if (isErr_(ex)) return { ok: false, err: ex.hgl };
  var msg = String((ex && ex.message) || ex);
  if (/too many times|quota|limit exceeded|bandwidth/i.test(msg)) {
    return { ok: false, err: { code: 'QUOTA', msg: 'Máy chủ giáo xứ đã dùng hết lượt miễn phí hôm nay, sẽ tự gửi lại sau.', retry: 3600 } };
  }
  if (/lock/i.test(msg) && /timeout|timed out/i.test(msg)) {
    return { ok: false, err: { code: 'LOCK_TIMEOUT', msg: 'Máy chủ đang bận, sẽ tự gửi lại sau giây lát.', retry: 5 } };
  }
  log_('loi', clip_(where, 40), '', clip_((ex && ex.stack) || msg, 400));
  return { ok: false, err: { code: 'SERVER', msg: 'Máy chủ gặp lỗi, sẽ tự thử lại sau.', retry: 30 } };
}

function handleGet_(e) {
  beginRequest_();
  var q = (e && e.parameter) || {};
  var a = s_(q.a) || 'ping';
  try {
    if (!isSetup_()) throw err_('SETUP_REQUIRED', 'Máy chủ giáo xứ chưa cài đặt xong (admin cần chạy caiDatLanDau).');
    if (a === 'ping') return okOut_(ping_());
    if (a === 'pub') return okOut_(pub_(q));
    if (a === 'snap') return okOut_(snap_(q));
    throw err_('BAD_REQUEST', 'Không hỗ trợ yêu cầu: ' + clip_(a, 30));
  } catch (ex) {
    return errOut_(ex, 'GET ' + a);
  }
}

function handlePost_(e) {
  beginRequest_();
  var me = null, a = '';
  try {
    var body = e && e.postData && e.postData.contents;
    if (!body) throw err_('BAD_REQUEST', 'Thiếu nội dung yêu cầu.');
    if (body.length > 2000000) throw err_('BAD_REQUEST', 'Yêu cầu quá lớn.');
    var req = parseJson_(body, null);
    if (!req || typeof req !== 'object' || Array.isArray(req)) throw err_('BAD_REQUEST', 'Yêu cầu không phải JSON hợp lệ.');
    if (Number(req.api) !== HGL.API) throw err_('VERSION_UNSUPPORTED', 'Ứng dụng cần cập nhật để kết nối với máy chủ giáo xứ.');
    if (!isSetup_()) throw err_('SETUP_REQUIRED', 'Máy chủ giáo xứ chưa cài đặt xong (admin cần chạy caiDatLanDau).');
    var min = s_(cfg_().app_toi_thieu);
    if (min && cmpVer_(s_(req.app) || '0', min) < 0) {
      throw err_('VERSION_UNSUPPORTED', 'Phiên bản app quá cũ. Hãy cập nhật lên ' + min + ' trở lên.');
    }
    if (bump_('q:' + today_(), 21600) > HGL.DAILY_POST_MAX) {
      throw err_('QUOTA', 'Máy chủ giáo xứ đã nhận quá nhiều yêu cầu hôm nay, sẽ tự gửi lại sau.', 3600);
    }
    a = s_(req.a);
    var p = req.p && typeof req.p === 'object' && !Array.isArray(req.p) ? req.p : {};
    var res;
    if (a === 'basket.add') res = basketAdd_(p);
    else if (a === 'mass.checkin') res = massCheckin_(p);
    else if (a === 'auth.login') res = login_(p);
    else if (has_(AUTHED_ACTIONS, a)) {
      me = auth_(req);
      rate_('a:' + me.m, HGL.RATE_PER_MIN, 60);
      res = routeAuthed_(me, a, p);
    } else throw err_('BAD_REQUEST', 'Thao tác không hỗ trợ: ' + clip_(a, 40));
    return okOut_(res, me);
  } catch (ex) {
    return errOut_(ex, a || 'POST');
  }
}

function routeAuthed_(me, a, p) {
  switch (a) {
    case 'auth.changePin': return changePin_(me, p);
    case 'teacher.pull': return teacherPull_(me, p);
    case 'teacher.shared': return teacherShared_(me, p);
    case 'teacher.linkSlips': return linkSlips_(me, p);
    case 'batch': return batch_(me, p);
    case 'admin.pull': return adminPull_(me);
    case 'admin.upsert': return adminUpsert_(me, p);
    case 'admin.delete': return adminDelete_(me, p);
    case 'admin.importStudents': return adminImportStudents_(me, p);
    case 'admin.genCodes': return adminGenCodes_(me, p);
    case 'admin.rotateClassKey': return adminRotateClassKey_(me, p);
    case 'admin.resetPin': return adminResetPin_(me, p);
    case 'admin.rebuild': return adminRebuild_(me);
    case 'admin.health': return adminHealth_(me);
    case 'admin.makeViews': return adminMakeViews_(me);
  }
  throw err_('BAD_REQUEST', 'Thao tác không hỗ trợ: ' + clip_(a, 40));
}
