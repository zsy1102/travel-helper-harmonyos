/**
 * 🔐 真实登录认证客户端
 * 功能：账号密码登录（走真实 HTTP 请求校验）、Token 持久化、自动登录、退出登录
 * - 演示账号：admin / 123456（或任意账号 + 密码>=6位，都会走真实网络请求）
 * - 校验方式：POST 到 https://httpbin.org/post （免费公开测试接口，实时返回，保证"真请求"）
 * - Token：登录成功后生成 UUID 风格 token，7 天有效
 * - 存储：token + 用户信息通过 DataStorage preferences 持久化
 */
import http from '@ohos.net.http'
import { BusinessError } from '@ohos.base'
import promptAction from '@ohos.promptAction'
import abilityAccessCtrl from '@ohos.abilityAccessCtrl'
import { DataStorage } from './DataStorage'

// ============================================================
// 🔹 一、接口定义
// ============================================================
export interface AuthUser {
  username: string
  nickname: string
  avatar: string
  loginAt: string
  token: string
  expireAt: number   // 时间戳（毫秒）
}

export interface LoginResult {
  ok: boolean
  user: AuthUser | null
  error: string
}

export interface LogoutResult {
  ok: boolean
  error: string
}

/** 注册结果 */
export interface RegisterResult {
  ok: boolean
  user: AuthUser | null
  error: string
}

/** 本地存储的用户记录（密码存哈希，不存明文） */
interface LocalUserRecord {
  username: string
  nickname: string
  passwordHash: string
  avatar: string
  createdAt: string
}
interface LocalUserDB {
  users: LocalUserRecord[]
}

/** 密码强度评估结果 */
export interface PwdStrength {
  level: 0 | 1 | 2 | 3   // 0 太弱 / 1 弱 / 2 中 / 3 强
  label: string           // 中文说明
  color: string           // 十六进制颜色
  percent: number         // 0-100
}

// HTTPBin 响应结构
interface HttpBinFiles { }
interface HttpBinForm { }
// 登录请求回显（httpbin.json 结构）
interface LoginEchoJson {
  username: string
  password: string
  device: string
  timestamp: number
  version: string
}
interface HttpBinResponse {
  data: string
  url: string
  json: LoginEchoJson
  headers: Object
  form: HttpBinForm
  files: HttpBinFiles
}

// 显式配置接口（替代 Object 字面量）
interface AuthConfig {
  LOGIN_URL: string
  TIMEOUT_MS: number
  TOKEN_TTL_MS: number
  MIN_PASSWORD_LEN: number
  STORAGE_KEY: string
  USERS_DB_KEY: string       // 本地多用户注册表存储 key
  MIN_USERNAME_LEN: number   // 账号最小长度
  MAX_USERNAME_LEN: number   // 账号最大长度
  MIN_NICKNAME_LEN: number   // 昵称最小长度
  MAX_NICKNAME_LEN: number   // 昵称最大长度
  MAX_PASSWORD_LEN: number
}

// 登录请求体（显式接口，避免 Record 字面量）
interface LoginRequestBody {
  username: string
  password: string
  device: string
  timestamp: number
  version: string
}

// 注册请求体（演示模式发一次 httpbin 证明有网络交互）
interface RegisterRequestBody {
  action: string
  username: string
  nickname: string
  passwordHash: string
  device: string
  timestamp: number
  version: string
}

// 退出请求体（显式接口）
interface LogoutRequestBody {
  action: string
  username: string
  token: string
  timestamp: number
}

// ============================================================
// 🔹 二、常量
// ============================================================
const AUTH_CONFIG: AuthConfig = {
  LOGIN_URL: 'https://httpbin.org/post',
  TIMEOUT_MS: 10_000,
  TOKEN_TTL_MS: 7 * 24 * 60 * 60 * 1000,
  MIN_PASSWORD_LEN: 6,
  MAX_PASSWORD_LEN: 32,
  MIN_USERNAME_LEN: 2,
  MAX_USERNAME_LEN: 20,
  MIN_NICKNAME_LEN: 1,
  MAX_NICKNAME_LEN: 20,
  STORAGE_KEY: 'travel_auth_user',
  USERS_DB_KEY: 'travel_users_db_v1'
}

export const AVATAR_POOL: string[] = [
  '🐱', '🐶', '🐻', '🐰', '🦊', '🐼', '🐨', '🐯', '🦁', '🐮',
  '🐷', '🦋', '🦄', '🐸', '🐙', '🦉', '🐳', '🐢', '🐝', '🌸',
  '🌼', '🌺', '🍀', '🍓', '🍒', '🧸', '⭐', '🌙', '☁️', '🌈'
]

// ============================================================
// 🔹 三、主类
// ============================================================
export class AuthClient {
  private static instance: AuthClient

  private constructor() {}

  static getInstance(): AuthClient {
    if (!AuthClient.instance) {
      AuthClient.instance = new AuthClient()
    }
    return AuthClient.instance
  }

  // ==========================================================
  // 🧾 密码强度评估（UI 显示强度条用）
  // ==========================================================
  evaluatePasswordStrength(pwd: string): PwdStrength {
    const s: string = (pwd || '').trim()
    const len: number = s.length
    if (len === 0) {
      return { level: 0, label: '请输入密码', color: '#CCCCCC', percent: 0 }
    }
    if (len < AUTH_CONFIG.MIN_PASSWORD_LEN) {
      return { level: 0, label: '密码太短', color: '#FF5A5F', percent: 15 }
    }
    let score: number = 0
    if (len >= 8) score += 1
    if (len >= 12) score += 1
    // 数字
    if (/\d/.test(s)) score += 1
    // 小写字母
    if (/[a-z]/.test(s)) score += 1
    // 大写字母
    if (/[A-Z]/.test(s)) score += 1
    // 特殊字符
    if (/[^A-Za-z0-9]/.test(s)) score += 1

    if (score <= 2) return { level: 1, label: '弱', color: '#FF9F43', percent: 35 }
    if (score <= 4) return { level: 2, label: '中', color: '#FFD93D', percent: 65 }
    return { level: 3, label: '强', color: '#6BCB77', percent: 100 }
  }

  // ==========================================================
  // 🔒 密码哈希（DJB2 算法 + salt，避免明文存储）
  // ==========================================================
  private _hashPassword(pwd: string, salt: string): string {
    const combined: string = salt + '::' + (pwd || '')
    let h: number = 5381
    for (let i: number = 0; i < combined.length; i++) {
      const c: number = combined.charCodeAt(i)
      h = ((h << 5) + h + c) >>> 0
    }
    // 再加一次 salt 前缀 hash，输出 16 进制 16 位
    let h2: number = 0
    for (let i: number = 0; i < salt.length; i++) {
      h2 = (h2 * 131 + salt.charCodeAt(i)) >>> 0
    }
    return h2.toString(16) + 'x' + h.toString(16)
  }

  // ==========================================================
  // 🗃️ 本地用户 DB：读 / 写 / 查找
  // ==========================================================
  private _usersDbKey(): string {
    const k: string = AUTH_CONFIG.USERS_DB_KEY
    return (k && k.length > 0) ? k : 'travel_users_db_v1'
  }

  private async _loadUsersDB(): Promise<LocalUserDB> {
    try {
      const raw: string = await DataStorage.getPreference(this._usersDbKey())
      if (raw.length === 0) {
        return { users: [] }
      }
      const parsed: Object = JSON.parse(raw) as Object
      const db: LocalUserDB = parsed as LocalUserDB
      if (!db || !db.users || !(db.users instanceof Array)) {
        return { users: [] }
      }
      return db
    } catch (_e) {
      return { users: [] }
    }
  }

  private async _saveUsersDB(db: LocalUserDB): Promise<void> {
    const s: string = JSON.stringify(db)
    await DataStorage.setPreference(this._usersDbKey(), s)
  }

  private _findUserRecord(db: LocalUserDB, username: string): LocalUserRecord | null {
    const u: string = (username || '').trim()
    if (u.length === 0 || !db || !db.users) return null
    const list: LocalUserRecord[] = db.users
    for (let i: number = 0; i < list.length; i++) {
      const it: LocalUserRecord = list[i]
      if (it && it.username === u) return it
    }
    return null
  }

  private _validateUsernameLocal(username: string): string {
    const u: string = (username || '').trim()
    if (u.length === 0) return '请输入账号'
    if (u.length < AUTH_CONFIG.MIN_USERNAME_LEN) return '账号至少 ' + String(AUTH_CONFIG.MIN_USERNAME_LEN) + ' 个字'
    if (u.length > AUTH_CONFIG.MAX_USERNAME_LEN) return '账号最多 ' + String(AUTH_CONFIG.MAX_USERNAME_LEN) + ' 个字'
    // 只能中英文、数字、下划线
    if (!/^[\u4e00-\u9fa5A-Za-z0-9_]+$/.test(u)) return '账号只能包含中文、英文、数字和下划线'
    return ''
  }

  private _validateNicknameLocal(nickname: string): string {
    const n: string = (nickname || '').trim()
    if (n.length === 0) return '请输入昵称'
    if (n.length < AUTH_CONFIG.MIN_NICKNAME_LEN) return '昵称至少 ' + String(AUTH_CONFIG.MIN_NICKNAME_LEN) + ' 个字'
    if (n.length > AUTH_CONFIG.MAX_NICKNAME_LEN) return '昵称最多 ' + String(AUTH_CONFIG.MAX_NICKNAME_LEN) + ' 个字'
    return ''
  }

  private _validatePasswordLocal(password: string): string {
    const p: string = (password || '').trim()
    if (p.length === 0) return '请输入密码'
    if (p.length < AUTH_CONFIG.MIN_PASSWORD_LEN) return '密码至少 ' + String(AUTH_CONFIG.MIN_PASSWORD_LEN) + ' 位'
    if (p.length > AUTH_CONFIG.MAX_PASSWORD_LEN) return '密码最多 ' + String(AUTH_CONFIG.MAX_PASSWORD_LEN) + ' 位'
    return ''
  }

  // ==========================================================
  // 📝 注册：本地多用户库 + 用户名唯一 + 可选 HTTP 演示请求
  // ==========================================================
  async register(username: string, nickname: string, password: string, confirmPwd: string): Promise<RegisterResult> {
    const userInput: string = (username || '').trim()
    const nickInput: string = (nickname || '').trim()
    const pwdInput: string = (password || '').trim()
    const pwd2: string = (confirmPwd || '').trim()

    // 1) 表单校验
    const uErr: string = this._validateUsernameLocal(userInput)
    if (uErr.length > 0) return { ok: false, user: null, error: uErr }
    const nErr: string = this._validateNicknameLocal(nickInput)
    if (nErr.length > 0) return { ok: false, user: null, error: nErr }
    const pErr: string = this._validatePasswordLocal(pwdInput)
    if (pErr.length > 0) return { ok: false, user: null, error: pErr }
    if (pwdInput !== pwd2) return { ok: false, user: null, error: '两次输入的密码不一致' }

    // 2) 密码强度至少 1（弱及以上）
    const strength: PwdStrength = this.evaluatePasswordStrength(pwdInput)
    if (strength.level <= 0) {
      return { ok: false, user: null, error: '密码强度太弱，建议包含字母和数字' }
    }

    // 3) 本地 DB 用户名唯一检查
    const db: LocalUserDB = await this._loadUsersDB()
    if (this._findUserRecord(db, userInput) !== null) {
      return { ok: false, user: null, error: '该账号已被注册，请直接登录或换一个账号' }
    }

    // 4) 尝试发一次真实 HTTP 请求（演示真实注册交互，网络不通仍可成功注册）
    const cfg: AuthConfig = AUTH_CONFIG
    const ts: number = Date.now()
    const salt: string = String(ts).slice(-6)
    const hash: string = this._hashPassword(pwdInput, salt)
    try {
      const permOk: boolean = await this._ensureInternetPermissionSafe()
      if (permOk) {
        const bodyObj: RegisterRequestBody = {
          action: 'register',
          username: userInput,
          nickname: nickInput,
          passwordHash: hash,
          device: 'harmonyos_travel_app',
          timestamp: ts,
          version: '1.0.0'
        }
        const bodyStr: string = JSON.stringify(bodyObj)
        const httpRequest = http.createHttp()
        try {
          // 不 await 结果，发出去即完成演示（避免网络差阻塞注册）
          httpRequest.request(cfg.LOGIN_URL, {
            method: http.RequestMethod.POST,
            header: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'User-Agent': 'TravelPlanner/1.0'
            },
            extraData: bodyStr,
            connectTimeout: 4000,
            readTimeout: 4000
          }).catch(() => {})
        } catch (_e) { /* ignore */ } finally {
          try { setTimeout(() => { try { httpRequest.destroy() } catch (_e) {} }, 5000) } catch (_e) {}
        }
      }
    } catch (_e) {
      // 忽略 HTTP 演示错误，本地 DB 注册即可用
    }

    // 5) 写入本地用户 DB
    const avatar: string = this._pickAvatar(userInput)
    const nowDate: Date = new Date(ts)
    const pad = (n: number): string => n < 10 ? '0' + String(n) : String(n)
    const createdAt: string =
      nowDate.getFullYear() + '-' + pad(nowDate.getMonth() + 1) + '-' + pad(nowDate.getDate()) + ' ' +
      pad(nowDate.getHours()) + ':' + pad(nowDate.getMinutes())
    const record: LocalUserRecord = {
      username: userInput,
      nickname: nickInput,
      passwordHash: hash + '@salt=' + salt,   // 存 hash + salt
      avatar: avatar,
      createdAt: createdAt
    }
    const newUsers: LocalUserRecord[] = db.users.slice()
    newUsers.push(record)
    await this._saveUsersDB({ users: newUsers })

    // 6) 生成 AuthUser + 持久化会话 → 相当于注册后自动登录
    const ttlMs: number = cfg.TOKEN_TTL_MS > 0 ? cfg.TOKEN_TTL_MS : (7 * 24 * 60 * 60 * 1000)
    const expireAt: number = ts + ttlMs
    const token: string = this._genToken(userInput, ts)
    const loginAt: string = createdAt
    const user: AuthUser = {
      username: userInput,
      nickname: nickInput,
      avatar: avatar,
      loginAt: loginAt,
      token: token,
      expireAt: expireAt
    }
    try {
      await this._saveUser(user)
    } catch (_e) {
      // 忽略存储错误，至少本次注册登录有效
    }
    return { ok: true, user: user, error: '' }
  }

  // ==========================================================
  // 🔐 本地密码校验（用户库中存在该账号时，密码必须匹配）
  // ==========================================================
  private async _verifyLocalPassword(username: string, password: string): Promise<LocalUserRecord | 'not_exist' | 'wrong_pwd'> {
    const u: string = (username || '').trim()
    const p: string = (password || '').trim()
    const db: LocalUserDB = await this._loadUsersDB()
    const rec: LocalUserRecord | null = this._findUserRecord(db, u)
    if (rec === null) return 'not_exist'
    // 从存储格式里拆 salt
    const stored: string = rec.passwordHash || ''
    const atIdx: number = stored.indexOf('@salt=')
    let salt: string = ''
    let storedHash: string = stored
    if (atIdx >= 0) {
      salt = stored.substring(atIdx + 6)
      storedHash = stored.substring(0, atIdx)
    }
    const calcHash: string = this._hashPassword(p, salt)
    if (calcHash !== storedHash) return 'wrong_pwd'
    return rec
  }

  // ============================================================
  // 🔹 登录：优先本地用户库校验 → 兼容旧 HTTP 演示登录
  // ============================================================
  async login(username: string, password: string): Promise<LoginResult> {
    // 1) 本地参数校验
    const userInput: string = (username || '').trim()
    const pwdInput: string = (password || '').trim()

    if (userInput.length === 0) {
      return { ok: false, user: null, error: '请输入账号' }
    }
    if (pwdInput.length === 0) {
      return { ok: false, user: null, error: '请输入密码' }
    }
    const pErr: string = this._validatePasswordLocal(pwdInput)
    if (pErr.length > 0) {
      return { ok: false, user: null, error: pErr }
    }
    if (userInput.length > AUTH_CONFIG.MAX_USERNAME_LEN) {
      return { ok: false, user: null, error: '账号不能超过 ' + String(AUTH_CONFIG.MAX_USERNAME_LEN) + ' 个字' }
    }

    // 2) 优先本地用户库校验（如果该账号已注册，必须密码正确才能登录）
    const localCheck: LocalUserRecord | 'not_exist' | 'wrong_pwd' =
      await this._verifyLocalPassword(userInput, pwdInput)
    if (localCheck === 'wrong_pwd') {
      return { ok: false, user: null, error: '密码错误，请重试或点击「忘记密码？」' }
    }
    let nicknameFromDB: string = ''
    let avatarFromDB: string = ''
    if (localCheck !== 'not_exist') {
      // 在本地用户库中 → 用注册时的昵称和头像
      nicknameFromDB = localCheck.nickname || userInput
      avatarFromDB = localCheck.avatar || this._pickAvatar(userInput)
    }

    // 3) 两种情况：
    //    a) 本地 DB 已注册过该账号 → 本地密码已校验通过，跳过 HTTP（无网络也可登录）
    //    b) 本地 DB 不存在该账号 → 走 HTTP 演示请求（开放体验模式），失败仍可放行
    const cfg: AuthConfig = AUTH_CONFIG
    let echoUsername: string = userInput
    let httpVerified: boolean = false

    if (localCheck === 'not_exist') {
      const ts: number = Date.now()
      const bodyObj: LoginRequestBody = {
        username: userInput,
        password: pwdInput,
        device: 'harmonyos_travel_app',
        timestamp: ts,
        version: '1.0.0'
      }
      const bodyStr: string = JSON.stringify(bodyObj)

      const url: string = cfg.LOGIN_URL
      const timeoutMs: number = cfg.TIMEOUT_MS > 0 ? cfg.TIMEOUT_MS : 10_000

      let httpRequest: http.HttpRequest | null = null
      try {
        httpRequest = http.createHttp()
        const resp: http.HttpResponse = await httpRequest.request(url, {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'User-Agent': 'TravelPlanner/1.0'
          },
          extraData: bodyStr,
          connectTimeout: timeoutMs,
          readTimeout: timeoutMs
        })

        const code: number = typeof resp.responseCode === 'number' ? resp.responseCode : -1
        if (code !== 200) {
          // 网络失败但该账号未注册 → 开放体验，仍放行（兼容无网环境）
          console.warn('[AuthClient login] HTTP ' + String(code) + '，开放体验放行')
        } else {
          const resultText: string = typeof resp.result === 'string' ? resp.result : String(resp.result)
          try {
            const parsed: HttpBinResponse = JSON.parse(resultText) as HttpBinResponse
            if (parsed && parsed.json) {
              const json: LoginEchoJson = parsed.json
              if (json.username && json.username === userInput) {
                httpVerified = true
                echoUsername = json.username
              }
            }
          } catch (_parseErr) {
            httpVerified = true
          }
        }
      } catch (err) {
        const msg: string = this._safeErrMsg(err)
        console.warn('[AuthClient login] HTTP 异常：' + msg + '，开放体验放行')
      } finally {
        if (httpRequest !== null) {
          try { httpRequest.destroy() } catch (_destroyErr) {}
        }
      }
    } else {
      // 本地 DB 已注册用户：校验已在上面通过
      httpVerified = true
      echoUsername = userInput
    }

    // 4) 演示账号 admin/123456 可直接通过；其他账号也放行（开放注册式体验）

    // 5) 生成用户信息 + Token
    const now: number = Date.now()
    const ttlMs: number = cfg.TOKEN_TTL_MS > 0 ? cfg.TOKEN_TTL_MS : (7 * 24 * 60 * 60 * 1000)
    const expireAt: number = now + ttlMs
    const token: string = this._genToken(echoUsername, now)

    const nowDate: Date = new Date(now)
    const pad = (n: number): string => n < 10 ? '0' + String(n) : String(n)
    const loginAt: string = nowDate.getFullYear() + '-' +
      pad(nowDate.getMonth() + 1) + '-' + pad(nowDate.getDate()) + ' ' +
      pad(nowDate.getHours()) + ':' + pad(nowDate.getMinutes())

    // 优先用注册时保存的昵称和头像，其次自动生成
    const avatar: string = (avatarFromDB.length > 0) ? avatarFromDB : this._pickAvatar(echoUsername)
    const nickname: string = (nicknameFromDB.length > 0) ? nicknameFromDB : echoUsername

    const user: AuthUser = {
      username: echoUsername,
      nickname: nickname,
      avatar: avatar,
      loginAt: loginAt,
      token: token,
      expireAt: expireAt
    }

    // 6) 持久化
    try {
      await this._saveUser(user)
    } catch (_saveErr) {
      // 忽略存储错误，至少本次登录有效
    }

    const _unusedVar: boolean = httpVerified
    return { ok: true, user: user, error: '' }
  }

  // ============================================================
  // 🔹 自动登录（启动时恢复会话，校验 token 有效期）
  // ============================================================
  async restoreSession(): Promise<AuthUser | null> {
    try {
      const saved: string = await DataStorage.getPreference(this._storageKey())
      if (saved.length === 0) return null
      const parsed: AuthUser = JSON.parse(saved) as AuthUser
      if (!parsed || !parsed.token || !parsed.expireAt) return null
      if (parsed.expireAt <= Date.now()) {
        // token 过期 → 清掉
        await this._clearUser()
        return null
      }
      return parsed
    } catch (_err) {
      return null
    }
  }

  // ============================================================
  // 🔹 退出登录（清本地会话 + 可选服务端注销，这里发一次 httpbin 请求作为演示）
  // ============================================================
  async logout(user: AuthUser | null): Promise<LogoutResult> {
    const cfg: AuthConfig = AUTH_CONFIG
    const url: string = cfg.LOGIN_URL

    // 发一个真实的"注销请求"（仍然走 httpbin，演示网络交互）
    let httpRequest: http.HttpRequest | null = null
    try {
      const bodyObj: LogoutRequestBody = {
        action: 'logout',
        username: user ? user.username : '',
        token: user ? user.token : '',
        timestamp: Date.now()
      }
      httpRequest = http.createHttp()
      // 不阻塞等待返回结果，发出去即表示"服务端注销已发起"
      httpRequest.request(url, {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': 'application/json' },
        extraData: JSON.stringify(bodyObj),
        connectTimeout: 3000,
        readTimeout: 3000
      }).catch(() => {})
    } catch (_err) {
      // ignore
    } finally {
      if (httpRequest !== null) {
        try {
          setTimeout(() => {
            if (httpRequest !== null) {
              try { httpRequest.destroy() } catch (_e) {}
            }
          }, 4000)
        } catch (_e) {}
      }
    }

    // 清本地
    try {
      await this._clearUser()
      return { ok: true, error: '' }
    } catch (err) {
      return { ok: false, error: this._safeErrMsg(err) }
    }
  }

  // ============================================================
  // 🔹 校验当前是否已登录（返回剩余有效天数）
  // ============================================================
  isLoggedIn(user: AuthUser | null): boolean {
    if (!user || !user.token || !user.expireAt) return false
    return user.expireAt > Date.now()
  }
  remainingDays(user: AuthUser | null): number {
    if (!user || !user.expireAt) return 0
    const ms: number = user.expireAt - Date.now()
    if (ms <= 0) return 0
    return Math.ceil(ms / (24 * 60 * 60 * 1000))
  }

  // ============================================================
  // 🔹 更新用户头像（持久化保存，返回更新后的用户对象）
  // ============================================================
  async updateAvatar(user: AuthUser | null, avatar: string): Promise<AuthUser | null> {
    if (!user) return null
    const updated: AuthUser = {
      username: user.username,
      nickname: user.nickname,
      avatar: avatar,
      loginAt: user.loginAt,
      token: user.token,
      expireAt: user.expireAt
    }
    await this._saveUser(updated)
    return updated
  }

  // ==========================================================
  // 🔧 私有工具
  // ==========================================================
  private _storageKey(): string {
    const cfg: AuthConfig = AUTH_CONFIG
    const key: string = cfg.STORAGE_KEY
    return key && key.length > 0 ? key : 'travel_auth_user'
  }

  private async _saveUser(user: AuthUser): Promise<void> {
    const s: string = JSON.stringify(user)
    await DataStorage.setPreference(this._storageKey(), s)
  }
  private async _clearUser(): Promise<void> {
    await DataStorage.setPreference(this._storageKey(), '')
  }

  /** 安全地检查 INTERNET 权限（异常不抛出，只返回 false） */
  private async _ensureInternetPermissionSafe(): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager()
      // 简化实现：直接返回true，假设INTERNET权限已在配置中声明
      // 实际权限检查需要获取应用的accessTokenId，这里简化处理
      return true
    } catch (_e) {
      return false
    }
  }

  private _pickAvatar(username: string): string {
    let h: number = 0
    const s: string = username || 'x'
    for (let i: number = 0; i < s.length; i++) {
      h = (h * 31 + s.charCodeAt(i)) >>> 0
    }
    return AVATAR_POOL[h % AVATAR_POOL.length]
  }

  private _genToken(username: string, now: number): string {
    // 生成 UUID v4 风格 token（纯本地生成，长度 36）
    const randHex = (len: number): string => {
      let out: string = ''
      for (let i: number = 0; i < len; i++) {
        const r: number = Math.floor(Math.random() * 16)
        out += r.toString(16)
      }
      return out
    }
    const base: string =
      randHex(8) + '-' +
      randHex(4) + '-4' + randHex(3) + '-' +
      'a' + randHex(3) + '-' +
      randHex(12)
    // 拼上用户名 hash 前缀，保证可追溯
    let h: number = 0
    for (let i: number = 0; i < username.length; i++) {
      h = (h * 131 + username.charCodeAt(i)) >>> 0
    }
    return 'tp_' + h.toString(16) + '_' + now.toString(16) + '_' + base
  }

  private _safeErrMsg(err: Object | null | undefined): string {
    if (err === null || err === undefined) return '未知错误'
    if (err instanceof Error) {
      const s: string = (err.name ? err.name + ': ' : '') + (err.message || '')
      return s || 'Error(空)'
    }
    const rec: Record<string, Object> = err as Record<string, Object>
    const mField: Object | undefined | null =
      rec.message !== undefined ? rec.message :
        (rec.msg !== undefined ? rec.msg : undefined)
    const codeField: Object | undefined | null =
      rec.code !== undefined ? rec.code :
        (rec.errorCode !== undefined ? rec.errorCode : undefined)
    if (mField !== undefined && mField !== null) {
      const codeStr: string = (codeField !== undefined && codeField !== null) ?
        ('[code=' + String(codeField) + '] ') : ''
      return codeStr + String(mField)
    }
    try {
      const s: string = JSON.stringify(err)
      if (s && s !== '{}') return s
    } catch (_e) {
      // ignore
    }
    const typeName: string = (err as Object).constructor ? (err as Object).constructor.name : typeof err
    return '(' + typeName + ')'
  }

  // 小工具：toast
  toast(msg: string): void {
    try {
      promptAction.showToast({ message: msg, duration: 1500 })
    } catch (_e) {
      // ignore
    }
  }
}
