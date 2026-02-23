/*
 * ESP32 Firebase Smart Home Controller
 * Relay IN1=16,IN2=17,IN3=18,IN4=19 | DHT11=4 | Light=34
 * Buttons K1=14,K2=27,K3=26,K4=25
 *
 * Libraries: Firebase ESP32 Client (Mobizt), DHT (Adafruit), WiFiManager
 * (tzapu)
 *
 * !! Arduino IDE: Tools → Partition Scheme → "Huge APP (3MB No OTA)" !!
 *
 * First boot: AP "SmartHome-Setup"/12345678 → browser 192.168.4.1
 *             Login admin/123456 → chon WiFi → luu
 */

#include <DHT.h>
#include <Firebase_ESP_Client.h>
#include <WiFi.h>
#include <WiFiManager.h>
#include <addons/TokenHelper.h>

// ── FIREBASE ──────────────────────────────────────────────────
#define API_KEY "AIzaSyDo13Jc2stHQ_R3JgHTfn_yvSR7AXEUUlU"
#define DB_URL                                                                 \
  "https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app"

// ── PORTAL ────────────────────────────────────────────────────
static const char *AP_NAME = "SmartHome-Setup";
static const char *AP_PASS = "12345678";
static const char *P_USER = "admin";
static const char *P_PASS = "123456";
static bool loggedIn = false;
WiFiManager wm;

// ── OVERHEAT ──────────────────────────────────────────────────
#define TEMP_MAX 45.0f
#define TEMP_SAFE 42.0f

// ── PINS ──────────────────────────────────────────────────────
const int RELAY_PINS[4] = {16, 17, 18, 19};
const int BTN_PINS[4] = {14, 27, 26, 25};
#define DHT_PIN 4
#define LIGHT_PIN 34

DHT dht(DHT_PIN, DHT11);
FirebaseData fbdo, fbStream;
FirebaseAuth auth;
FirebaseConfig fbCfg;

bool relayState[4] = {false, false, false, false};
bool lastBtn[4] = {HIGH, HIGH, HIGH, HIGH};
bool stableBtn[4] = {HIGH, HIGH, HIGH, HIGH};
bool pendingFB[4] = {false, false, false, false};
unsigned long btnTime[4] = {0, 0, 0, 0};
bool overheat = false;
unsigned long lastSensor = 0;
bool relayStreamOk = false;
unsigned long lastStreamRetry = 0;
const String BASE = "/smart_home";

// =============================================================
//  HTML PORTAL (minified)
// =============================================================
static const char LOGIN_HTML[] PROGMEM =
    "<html><head><meta charset=utf-8>"
    "<meta name=viewport content='width=device-width,initial-scale=1'>"
    "<style>"
    "body{font:14px system-ui;background:#0b1220;color:#e5e7eb;"
    "display:flex;align-items:center;justify-content:center;min-height:100vh;"
    "margin:0}"
    ".c{width:min(340px,94vw);background:#111a2e;border-radius:16px;"
    "padding:20px;border:1px solid #334}"
    "h2{margin:0 0 16px;color:#93c5fd;font-size:16px}"
    "input{display:block;width:100%;padding:9px;border-radius:10px;"
    "border:1px solid #334;background:#0b1220;color:#e5e7eb;margin-bottom:10px}"
    "button{width:100%;padding:10px;border-radius:99px;border:none;"
    "background:linear-gradient(135deg,#3b82f6,#6366f1);color:#fff;"
    "font-weight:700;cursor:pointer}"
    ".e{color:#fb7185;font-size:12px;text-align:center;margin-top:8px}"
    "</style></head><body><div class=c>"
    "<h2>&#127968; SmartHome Setup</h2>"
    "<form method=POST action=/login>"
    "<input name=user placeholder=Username required>"
    "<input name=pass type=password placeholder=Password required>"
    "<button>&#128274; Dang nhap</button></form>"
    "<div class=e>%E%</div></div></body></html>";

// ── Danh sach WiFi ────────────────────────────────────────────
String wifiListHTML() {
  int n = WiFi.scanNetworks();
  if (n <= 0)
    return "<p style='color:#9ca3af'>Khong co mang.</p>";
  String o = "<div style='max-height:190px;overflow:auto;"
             "border:1px solid #334;border-radius:10px;padding:4px'>";
  for (int i = 0; i < n; i++) {
    String s = WiFi.SSID(i);
    String safe = s;
    safe.replace("'", "\\'");
    o += "<div onclick=\"document.getElementById('s').value='" + safe +
         "'\" "
         "style='padding:8px;cursor:pointer;border-bottom:1px solid #1e2a3a'>"
         "<b>" +
         s + "</b> <small style='color:#9ca3af'>" + String(WiFi.RSSI(i)) +
         "dBm</small></div>";
  }
  o += "</div>";
  WiFi.scanDelete();
  return o;
}

// ── Trang Login ───────────────────────────────────────────────
void sendLogin(const String &err = "") {
  String p = FPSTR(LOGIN_HTML);
  p.replace("%E%", err);
  wm.server->send(200, "text/html", p);
}

// ── Trang WiFi Setup ──────────────────────────────────────────
void sendWifi() {
  if (!loggedIn) {
    wm.server->sendHeader("Location", "/", true);
    wm.server->send(302, "text/plain", "");
    return;
  }
  String p =
      "<html><head><meta charset=utf-8>"
      "<meta name=viewport content='width=device-width,initial-scale=1'>"
      "<style>"
      "body{font:14px system-ui;background:#0b1220;color:#e5e7eb;"
      "display:flex;align-items:center;justify-content:center;min-height:100vh;"
      "margin:0}"
      ".c{width:min(400px,94vw);background:#111a2e;border-radius:16px;"
      "padding:20px;border:1px solid #334}"
      "h2{margin:0 0 10px;color:#86efac}"
      "input{display:block;width:100%;padding:9px;border-radius:10px;"
      "border:1px solid #334;background:#0b1220;color:#e5e7eb;margin:6px 0 "
      "10px}"
      ".g{width:100%;padding:10px;border-radius:99px;border:none;"
      "color:#fff;font-weight:700;cursor:pointer;margin-top:6px}"
      "</style></head><body><div class=c>"
      "<h2>&#128225; WiFi Setup</h2>"
      "<p style='font-size:12px;color:#9ca3af'>AP: <b>SmartHome-Setup</b></p>" +
      wifiListHTML() +
      "<form method=GET action=/wifisave style='margin-top:10px'>"
      "<input id=s name=s placeholder='SSID' required>"
      "<input name=p type=password placeholder='Password'>"
      "<button class=g style='background:#16a34a'>&#128190; Luu &amp; Ket "
      "noi</button>"
      "</form>"
      "<form method=GET action=/reset>"
      "<button class=g style='background:#dc2626'>&#128260; Reset WiFi</button>"
      "</form>"
      "</div></body></html>";
  wm.server->send(200, "text/html", p);
}

// ── Bind routes ───────────────────────────────────────────────
void bindRoutes() {
  if (!wm.server)
    return;

  wm.server->on("/", []() {
    if (loggedIn) {
      wm.server->sendHeader("Location", "/wifi", true);
      wm.server->send(302, "text/plain", "");
    } else {
      sendLogin();
    }
  });

  wm.server->on("/login", []() {
    if (!wm.server->hasArg("user") || !wm.server->hasArg("pass")) {
      sendLogin("Thieu thong tin.");
      return;
    }
    if (wm.server->arg("user") == P_USER && wm.server->arg("pass") == P_PASS) {
      loggedIn = true;
      wm.server->sendHeader("Location", "/wifi", true);
      wm.server->send(302, "text/plain", "");
    } else {
      loggedIn = false;
      sendLogin("Sai tai khoan.");
    }
  });

  wm.server->on("/wifi", []() { sendWifi(); });

  wm.server->on("/reset", []() {
    wm.server->send(200, "text/html",
                    "<html><body style='background:#0b1220;color:#e5e7eb;"
                    "display:flex;align-items:center;justify-content:center;"
                    "min-height:100vh'>"
                    "<p>Dang reset...</p></body></html>");
    delay(800);
    wm.resetSettings();
    ESP.restart();
  });
}

// ── Setup WiFi ────────────────────────────────────────────────
void setupWiFi() {
  WiFi.mode(WIFI_STA);
  loggedIn = false;
  wm.setConfigPortalTimeout(180);
  wm.setWebServerCallback(bindRoutes);
  std::vector<const char *> menu = {};
  wm.setMenu(menu);
  if (!wm.autoConnect(AP_NAME, AP_PASS))
    ESP.restart();
  Serial.println("WiFi OK: " + WiFi.localIP().toString());
}

// =============================================================
//  FIREBASE HELPERS
// =============================================================
void setRelay(int i, bool on) {
  relayState[i] = on;
  digitalWrite(RELAY_PINS[i], on ? LOW : HIGH);
}

void pushRelay(int i) {
  if (!Firebase.RTDB.setBool(
          &fbdo, (BASE + "/relays/relay" + String(i + 1)).c_str(),
          relayState[i])) {
    Serial.printf("[FB] pushRelay%d fail: %s\n", i + 1,
                  fbdo.errorReason().c_str());
  }
}

void forceAllOff() {
  for (int i = 0; i < 4; i++) {
    setRelay(i, false);
    Firebase.RTDB.setBool(
        &fbdo, (BASE + "/relays/relay" + String(i + 1)).c_str(), false);
  }
}

void streamCB(FirebaseStream data) {
  String path = data.dataPath();
  if (data.dataType() != "boolean")
    return;
  if (overheat) {
    // Reject ON commands when overheated
    for (int i = 0; i < 4; i++) {
      if (path == "/relay" + String(i + 1) && data.boolData()) {
        Firebase.RTDB.setBool(
            &fbdo, (BASE + "/relays/relay" + String(i + 1)).c_str(), false);
        Serial.printf("[OVH] Relay %d locked\n", i + 1);
      }
    }
    return;
  }
  for (int i = 0; i < 4; i++) {
    if (path == "/relay" + String(i + 1)) {
      bool s = data.boolData();
      if (s != relayState[i])
        setRelay(i, s);
    }
  }
}

void streamTO(bool t) {
  if (t) {
    Serial.println("Stream timeout");
    relayStreamOk = false;
  }
}

void startRelayStream() {
  if (!Firebase.ready())
    return;
  if (!Firebase.RTDB.beginStream(&fbStream, (BASE + "/relays").c_str())) {
    relayStreamOk = false;
    Serial.println("Stream err: " + fbStream.errorReason());
    return;
  }
  Firebase.RTDB.setStreamCallback(&fbStream, streamCB, streamTO);
  relayStreamOk = true;
  Serial.println("Relay stream OK");
}

// =============================================================
//  SETUP
// =============================================================
void setup() {
  Serial.begin(115200);

  for (int i = 0; i < 4; i++) {
    pinMode(RELAY_PINS[i], OUTPUT);
    digitalWrite(RELAY_PINS[i], HIGH); // OFF (active LOW)
  }
  for (int i = 0; i < 4; i++)
    pinMode(BTN_PINS[i], INPUT_PULLUP);
  dht.begin();

  setupWiFi();

  fbCfg.api_key = API_KEY;
  fbCfg.database_url = DB_URL;
  fbCfg.token_status_callback = tokenStatusCallback;
  if (!Firebase.signUp(&fbCfg, &auth, "", "")) {
    Serial.print("SignUp error: ");
    Serial.println(fbCfg.signer.signupError.message.c_str());
  }
  Firebase.begin(&fbCfg, &auth);
  Firebase.reconnectWiFi(true);
  fbdo.setResponseSize(4096);
  fbStream.setResponseSize(4096);

  for (int i = 0; i < 4; i++) {
    String path = BASE + "/relays/relay" + String(i + 1);
    if (Firebase.RTDB.getBool(&fbdo, path.c_str())) {
      setRelay(i, fbdo.boolData());
    } else {
      Firebase.RTDB.setBool(&fbdo, path.c_str(), false);
    }
  }

  startRelayStream();

  Serial.println("=== Ready ===");
}

// =============================================================
//  LOOP
// =============================================================
void loop() {
  // ── Buttons ─────────────────────────────────────────────────
  for (int i = 0; i < 4; i++) {
    bool r = digitalRead(BTN_PINS[i]);
    if (r != lastBtn[i])
      btnTime[i] = millis();
    lastBtn[i] = r;
    if ((millis() - btnTime[i]) > 50) {
      if (r == LOW && stableBtn[i] == HIGH) {
        if (overheat) {
          Serial.printf("[OVH] K%d locked\n", i + 1);
        } else {
          // B1: Doi relay NGAY (GPIO, khong phu thuoc mang)
          setRelay(i, !relayState[i]);
          // B2: Danh dau push Firebase o buoc sau
          pendingFB[i] = true;
          Serial.printf("[BTN] K%d Relay%d %s\n", i + 1, i + 1,
                        relayState[i] ? "ON" : "OFF");
        }
      }
      stableBtn[i] = r;
    }
  }

  // Push Firebase cho relay pending (sau khi da bat/tat GPIO)
  if (Firebase.ready()) {
    for (int i = 0; i < 4; i++) {
      if (pendingFB[i]) {
        if (Firebase.RTDB.setBool(
                &fbdo, (BASE + "/relays/relay" + String(i + 1)).c_str(),
                relayState[i])) {
          pendingFB[i] = false;
        } else {
          Serial.printf("[FB] relay%d push fail: %s\n", i + 1,
                        fbdo.errorReason().c_str());
        }
      }
    }
  }

  // Keep Firebase stream alive and dispatch callbacks
  if (relayStreamOk && Firebase.ready()) {
    if (!Firebase.RTDB.readStream(&fbStream)) {
      Serial.print("Stream read err: ");
      Serial.println(fbStream.errorReason().c_str());
      relayStreamOk = false;
    }
  }

  // Retry stream when timeout/disconnect happens
  if (!relayStreamOk && Firebase.ready() && millis() - lastStreamRetry > 5000) {
    lastStreamRetry = millis();
    startRelayStream();
  }

  // ── Sensors every 5s ────────────────────────────────────────
  if (millis() - lastSensor >= 5000) {
    lastSensor = millis();

    float t = dht.readTemperature();
    float h = dht.readHumidity();

    // Overheat check truoc (GPIO, khong can mang)
    if (!isnan(t)) {
      if (!overheat && t >= TEMP_MAX) {
        overheat = true;
        forceAllOff();
        Serial.printf("[OVH] %.1fC!\n", t);
      } else if (overheat && t <= TEMP_SAFE) {
        overheat = false;
        Serial.printf("[SAFE] %.1fC\n", t);
      }
    }

    // Gop tat ca thanh 1 updateNode (1 request thay vi 6+)
    int lr = analogRead(LIGHT_PIN);
    FirebaseJson json;
    if (!isnan(t))
      json.set("sensors/temperature", t);
    if (!isnan(h))
      json.set("sensors/humidity", h);
    json.set("sensors/light", lr);
    json.set("sensors/light_percent", (int)map(lr, 0, 4095, 0, 100));
    json.set("status/online", WiFi.status() == WL_CONNECTED);
    json.set("status/uptime", (int)(millis() / 1000));
    json.set("status/overheat", overheat);
    Firebase.RTDB.updateNode(&fbdo, BASE.c_str(), &json);
  }
}
