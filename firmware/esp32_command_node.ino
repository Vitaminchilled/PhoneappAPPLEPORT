/*
 * ESP32_Command_Node BLE Firmware Reference
 * Supports both ASCII and raw-byte command payloads:
 *   '0' / 0x00 -> STATE_OFF   (LED off)
 *   '1' / 0x01 -> STATE_BLINK (LED blinking 500ms ON / 500ms OFF for unread fan alerts)
 *   '2' / 0x02 -> STATE_ON    (LED solid-on status indicator)
 *   'H' / 0x03 -> HEARTBEAT   (Updates lastHeartbeatMs to confirm active phone link)
 * Exposes both Blink GATT service profiles:
 *   - 0000ffe0-0000-1000-8000-00805f9b34fb / 0000ffe1-0000-1000-8000-00805f9b34fb
 *   - 19b10000-e8f2-537e-4f6c-d104768a1214 / 19b10001-e8f2-537e-4f6c-d104768a1214
 */

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>

#define DEVICE_NAME             "ESP32_Command_Node"
#define SERVICE_UUID            "0000ffe0-0000-1000-8000-00805f9b34fb"
#define CHARACTERISTIC_UUID     "0000ffe1-0000-1000-8000-00805f9b34fb"
#define ALT_SERVICE_UUID        "19b10000-e8f2-537e-4f6c-d104768a1214"
#define ALT_CHARACTERISTIC_UUID "19b10001-e8f2-537e-4f6c-d104768a1214"

// Default GPIO 2 (onboard LED); override with -DLED_PIN=15 for external GPIO 15 beacon LED
#ifndef LED_PIN
#define LED_PIN                 2
#endif
#define STATE_OFF           0
#define STATE_BLINK         1
#define STATE_ON            2

#define BLINK_INTERVAL_MS          500UL
#define HEARTBEAT_TIMEOUT_MS     90000UL
#define ADV_RESTART_DELAY_MS       500UL

volatile int ledState = STATE_OFF;
volatile unsigned long lastHeartbeatMs = 0;
volatile bool deviceConnected = false;
volatile bool needsAdvertisingRestart = false;
volatile unsigned long disconnectMs = 0;

volatile unsigned long lastBlinkToggleMs = 0;
volatile bool blinkLevel = false;

class NodeServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) override {
    deviceConnected = true;
    needsAdvertisingRestart = false;
    lastHeartbeatMs = millis();
    Serial.println("[BLE] Client connected");
  }

  void onDisconnect(BLEServer* pServer) override {
    deviceConnected = false;
    disconnectMs = millis();
    needsAdvertisingRestart = true;
    Serial.println("[BLE] Client disconnected — scheduling advertising restart");
  }
};

class CommandCharacteristicCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* pCharacteristic) override {
    auto value = pCharacteristic->getValue();
    if (value.length() == 0) return;

    char cmd = value[0];
    switch (cmd) {
      case '0':
      case 0x00:
        ledState = STATE_OFF;
        blinkLevel = false;
        lastHeartbeatMs = millis();
        Serial.println("[CMD] STATE_OFF (0)");
        break;

      case '1':
      case 0x01:
        ledState = STATE_BLINK;
        blinkLevel = true;
        lastBlinkToggleMs = millis();
        lastHeartbeatMs = millis();
        Serial.println("[CMD] STATE_BLINK (1)");
        break;

      case '2':
      case 0x02:
        ledState = STATE_ON;
        blinkLevel = true;
        lastHeartbeatMs = millis();
        Serial.println("[CMD] STATE_ON (2 - solid)");
        break;

      case 'H':
      case 0x03:
        lastHeartbeatMs = millis();
        Serial.println("[CMD] HEARTBEAT received");
        break;

      default:
        Serial.print("[CMD] Unknown command: ");
        Serial.println(cmd);
        break;
    }
  }
};

void setup() {
  Serial.begin(115200);
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);

  BLEDevice::init(DEVICE_NAME);
  BLEServer* pServer = BLEDevice::createServer();
  pServer->setCallbacks(new NodeServerCallbacks());

  auto* commandCallbacks = new CommandCharacteristicCallbacks();

  BLEService* pService = pServer->createService(SERVICE_UUID);
  BLECharacteristic* pCharacteristic = pService->createCharacteristic(
    CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ |
    BLECharacteristic::PROPERTY_WRITE |
    BLECharacteristic::PROPERTY_WRITE_NR
  );
  pCharacteristic->setCallbacks(commandCallbacks);
  pCharacteristic->setValue("0");
  pService->start();

  BLEService* pAltService = pServer->createService(ALT_SERVICE_UUID);
  BLECharacteristic* pAltCharacteristic = pAltService->createCharacteristic(
    ALT_CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ |
    BLECharacteristic::PROPERTY_WRITE |
    BLECharacteristic::PROPERTY_WRITE_NR
  );
  pAltCharacteristic->setCallbacks(commandCallbacks);
  pAltCharacteristic->setValue("0");
  pAltService->start();

  BLEAdvertising* pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->addServiceUUID(ALT_SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  pServer->getAdvertising()->start();

  Serial.println("[BLE] ESP32_Command_Node advertising...");
}

void loop() {
  // Read flags before their associated timestamps and millis() last to prevent cross-core races/underflow
  bool shouldRestartAdv = needsAdvertisingRestart;
  bool connected = deviceConnected;
  int state = ledState;
  unsigned long discTs = disconnectMs;
  unsigned long blinkTs = lastBlinkToggleMs;
  unsigned long hbTs = lastHeartbeatMs;
  unsigned long now = millis();

  if (shouldRestartAdv && !connected && (now - discTs >= ADV_RESTART_DELAY_MS)) {
    needsAdvertisingRestart = false;
    BLEDevice::startAdvertising();
    Serial.println("[BLE] Advertising restarted");
  }

  if (state == STATE_BLINK) {
    if (now - blinkTs >= BLINK_INTERVAL_MS) {
      lastBlinkToggleMs = now;
      blinkLevel = !blinkLevel;
    }
    digitalWrite(LED_PIN, blinkLevel ? HIGH : LOW);
  } else if (state == STATE_ON) {
    digitalWrite(LED_PIN, HIGH);
  } else {
    digitalWrite(LED_PIN, LOW);
  }

  // Optional heartbeat watchdog log when connected phone stops pinging
  if (connected && (now - hbTs > HEARTBEAT_TIMEOUT_MS)) {
    Serial.println("[BLE] Heartbeat timeout exceeded");
    lastHeartbeatMs = now;
  }

  delay(20);
}
