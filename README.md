# Smart Home Control (ESP32 + Firebase + Flutter)

README mô tả chi tiết toàn bộ hệ thống, luồng dữ liệu, cấu trúc và công nghệ sử dụng.

## 1. Tổng quan hệ thống

Hệ thống gồm 3 phần chính:
1. **ESP32**: điều khiển relay và gửi cảm biến.
2. **Firebase Realtime Database**: trung gian lưu trữ dữ liệu thời gian thực.
3. **App Flutter**: giao diện điều khiển và theo dõi.

Luồng dữ liệu chính:

```
App Flutter  <---->  Firebase Realtime Database  <---->  ESP32

- App: ghi lệnh bật/tắt relay, đọc trạng thái/cảm biến.
- Firebase: kho dữ liệu trung gian (real-time).
- ESP32: đọc lệnh từ Firebase, điều khiển relay, gửi cảm biến lên Firebase.
```

## 2. Luồng dữ liệu chi tiết

### 2.1. Bật/tắt relay
1. Người dùng bấm nút trong app.
2. App ghi `smart_home/relays/relayN = true/false`.
3. ESP32 nhận lệnh qua stream Firebase, bật/tắt relay thật.
4. ESP32 xác nhận trạng thái và giữ đồng bộ.

### 2.2. Cảm biến & trạng thái
1. ESP32 đọc DHT11 và cảm biến ánh sáng định kỳ.
2. ESP32 ghi dữ liệu vào `smart_home/sensors` và `smart_home/status`.
3. App lắng nghe Firebase và hiển thị.

## 3. Cấu trúc dữ liệu Firebase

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

## 4. Công nghệ sử dụng

### 4.1. ESP32
- Ngôn ngữ: C++ (Arduino)
- Libraries:
  - `Firebase_ESP_Client` (Mobizt) cho RTDB
  - `WiFiManager` (tzapu) cho cấu hình WiFi
  - `DHT` (Adafruit) cho cảm biến nhiệt/ẩm

### 4.2. App Flutter
- Flutter + Dart
- Firebase:
  - `firebase_core`
  - `firebase_database`
- State management: `provider`
- UI: `google_fonts`, `fl_chart`
- Desktop Windows dùng REST fallback (vì `firebase_database` plugin không có trên Windows).

## 5. Cấu trúc project

```
lib/
  main.dart                    // Khởi tạo Firebase + Provider
  firebase_options.dart        // Cấu hình Firebase
  services/firebase_service.dart // Kết nối Firebase, đọc/ghi dữ liệu
  models/device_state.dart     // Model trạng thái thiết bị
  screens/home_screen.dart     // UI chính

esp32_firmware/
  esp32_firebase_control/
    esp32_firebase_control.ino // Firmware ESP32
```

## 6. Firmware ESP32

Tính năng chính:
- Kết nối WiFi bằng AP portal lần đầu (`SmartHome-Setup`).
- Kết nối Firebase và duy trì stream `smart_home/relays`.
- Retry stream khi mất kết nối.
- Ghi dữ liệu cảm biến định kỳ.
- Chế độ bảo vệ quá nhiệt:
  - `TEMP_MAX`: 45°C -> tắt relay
  - `TEMP_SAFE`: 42°C -> cho phép bật lại

## 7. App Flutter

Tính năng:
- Hiển thị relay và cảm biến.
- Bật/tắt relay theo thời gian thực.
- Trạng thái online/offline và overheat.
- Desktop Windows dùng REST fallback để đọc/ghi Firebase.

## 8. Ghi chú quan trọng

- Firebase API key trong app **không phải bí mật**, nhưng rules nên giới hạn quyền đọc/ghi.
- Nếu dùng repo public, cân nhắc ẩn thông tin nhạy cảm.
- ESP32 cần `Partition Scheme: Huge APP (3MB No OTA)`.

## 9. Troubleshooting nhanh

### 9.1. App bấm relay không đổi
- Kiểm tra `smart_home/relays` có thay đổi không.
- Mở Serial Monitor ESP32 để xem log stream.

### 9.2. ESP32 không online
- Kiểm tra WiFi đã kết nối.
- `smart_home/status/online` phải cập nhật đúng.

### 9.3. Dữ liệu cảm biến không đổi
- Kiểm tra `Firebase.ready()`.
- Kiểm tra lỗi `fbdo.errorReason()`.

