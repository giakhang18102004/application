# Smart Home Control (ESP32 + Firebase + Flutter)

README này dành cho người mới. Mục tiêu là **bật/tắt relay trên ESP32 bằng app Flutter**, và xem dữ liệu cảm biến trên app.

## 1. Tổng quan hệ thống

```
App Flutter  <---->  Firebase Realtime Database  <---->  ESP32

- App: ghi lệnh bật/tắt relay, đọc trạng thái & dữ liệu cảm biến.
- Firebase: kho dữ liệu trung gian.
- ESP32: đọc lệnh từ Firebase, điều khiển relay, gửi cảm biến lên Firebase.
```

## 2. Cấu trúc dữ liệu Firebase

Node chính: `smart_home`

```
smart_home/
  relays/
    relay1: true/false
    relay2: true/false
    relay3: true/false
    relay4: true/false
  sensors/
    temperature: 31.4
    humidity: 64
    light: 4095
    light_percent: 100
  status/
    online: true/false
    uptime: 59
    overheat: true/false
```

## 3. Chuẩn bị

### 3.1. Phần cứng
- ESP32
- 4 relay (IN1=16, IN2=17, IN3=18, IN4=19)
- DHT11 (GPIO 4)
- Cảm biến ánh sáng (GPIO 34)
- Nút nhấn vật lý (K1=14, K2=27, K3=26, K4=25)

### 3.2. Phần mềm
- Arduino IDE (ESP32 core)
- Flutter SDK
- Firebase project + Realtime Database

## 4. Chạy ESP32

1. Mở file: `esp32_firmware/esp32_firebase_control/esp32_firebase_control.ino`
2. Arduino IDE: Tools → Partition Scheme → **"Huge APP (3MB No OTA)"**
3. Upload firmware lên ESP32
4. Lần đầu chạy:
   - ESP32 phát WiFi: `SmartHome-Setup`
   - Kết nối và mở `192.168.4.1`
   - Đăng nhập: `admin / 123456`
   - Chọn WiFi, lưu
5. Mở Serial Monitor 115200 để xem log

## 5. Chạy App Flutter

1. Cài dependencies:
   ```
   flutter pub get
   ```
2. Chạy app:
   - Android:
     ```
     flutter run -d <device_id>
     ```
   - Web:
     ```
     flutter run -d chrome
     ```

Lưu ý: Desktop Windows không có `firebase_database` plugin, nên app sẽ dùng REST fallback trong `lib/services/firebase_service.dart`.

## 6. File quan trọng

- `lib/services/firebase_service.dart`
  - Kết nối Firebase, đọc/ghi dữ liệu.
  - Desktop dùng REST fallback.

- `lib/models/device_state.dart`
  - Model trạng thái thiết bị (relay, cảm biến, online, overheat).

- `lib/screens/home_screen.dart`
  - Giao diện app.

- `esp32_firmware/esp32_firebase_control/esp32_firebase_control.ino`
  - Firmware ESP32.

## 7. Troubleshooting

### 7.1. App bấm relay nhưng không đổi
- Kiểm tra log Serial ESP32 xem có nhận lệnh hay không.
- Kiểm tra node `smart_home/relays` trên Firebase có thay đổi không.

### 7.2. ESP32 không online
- Kiểm tra WiFi đã kết nối chưa.
- Node `smart_home/status/online` phải cập nhật theo WiFi.

### 7.3. Firebase không nhận dữ liệu cảm biến
- Kiểm tra `Firebase.ready()` trong ESP32.
- Kiểm tra log lỗi `fbdo.errorReason()`.

## 8. Sơ đồ luồng hoạt động

```
App Flutter
   |  (bật/tắt relay)
   v
Firebase (smart_home/relays)
   |  (ESP32 stream)
   v
ESP32 bật/tắt relay thật

ESP32 cảm biến
   |  (ghi dữ liệu)
   v
Firebase (smart_home/sensors, status)
   |  (app đọc)
   v
App hiển thị số liệu
```

