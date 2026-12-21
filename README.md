# ดาร์บี้บรอว์ล (Derby Brawl)

เกม beat 'em up แนวตู้เกมยุค 90 ธีมฟุตบอลลีกอังกฤษ ทำไว้ให้แฟนบอลระบายอารมณ์ตอนทีมแพ้ ตัวละครทั้งหมดเป็นตัวล้อเลียน และไม่มีโลโก้จริง

**บทที่ 1 มี 4 ด่าน:** สนามแมนยู ลิเวอร์พูล อาร์เซน่อล และเชลซี แต่ละด่านมีฉาก 3 ช่วง และมีบอสที่มีท่าเฉพาะของตัวเอง

![มือถือจอนอน](docs/img/mobile_landscape.png)

## โครงสร้าง

| โฟลเดอร์ | ใช้ทำอะไร |
|---|---|
| `web/index.html` | ตัวเกมทั้งหมดในไฟล์เดียว เปิดในเบราว์เซอร์ได้เลย รูปฝังเป็น data URI ไว้ในไฟล์ |
| `android/` | โปรเจกต์ Android ที่ห่อเกมด้วย WebView เป็นจอนอนเต็มจอ เล่นออฟไลน์ได้ |
| `art/raw/` | ชีทตัวละครกับฉากต้นฉบับที่ gen จาก Gemini (พื้นเขียว #00FF00) |
| `art/foes`, `art/stages`, `art/boss1`, `art/tum`, `art/props` | รูปที่ตัดและย่อแล้ว |
| `tools/` | สคริปต์ตัดสไปรต์ ตัดฉาก ทำ mask สีเสื้อ และสร้างหน้าเกมสำหรับแอป |
| `docs/prompts.html` | prompt ทั้งหมดที่ใช้ gen รูป |

## ปุ่ม

- คอมพิวเตอร์: ลูกศรหรือ WASD เดิน · J ต่อย (คอมโบ 3 จังหวะ) · K เตะ · Space โดด · L ท่าพิเศษเมื่อเกจเชียร์เต็ม · P หยุด
- มือถือ: ปุ่มบนจอ (เล่นจอนอน)

## สร้าง APK

ต้องมี JDK 17 ขึ้นไป, Gradle 8.9 ขึ้นไป และ Android SDK (platform 35, build-tools 35)

```bash
python3 tools/make_app_html.py      # คัดลอกเกมเวอร์ชันล่าสุดเข้าแอป
cd android
echo "sdk.dir=/path/to/android-sdk" > local.properties
gradle assembleRelease
# ได้ไฟล์ที่ app/build/outputs/apk/release/app-release.apk
```

ตอนนี้ release ใช้กุญแจ debug ในการเซ็น ถ้าจะลง Play Store ต้องสร้างกุญแจจริงและเปลี่ยน `signingConfig` ใน `android/app/build.gradle`
ไฟล์กุญแจไม่ได้อยู่ใน repo
