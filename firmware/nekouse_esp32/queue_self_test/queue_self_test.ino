#include <LittleFS.h>

#include "../OfflineTelemetryQueue.h"
#include "../OfflineTelemetryQueue.cpp"

OfflineTelemetryQueue queue(LittleFS, "/queue-test.bin", "/queue-test.meta");

void fail(const char* reason) {
  Serial.print("QUEUE_SELF_TEST_FAIL:");
  Serial.println(reason);
  while (true) delay(1000);
}

TelemetryRecord recordWithTimestamp(int64_t timestampMs) {
  return TelemetryRecord{28.5F, 70.0F, 2000, 3000, 150, timestampMs};
}

void setup() {
  Serial.begin(115200);
  if (!LittleFS.begin(true)) fail("mount");
  if (!queue.begin()) fail("begin");
  if (!queue.clear()) fail("clear");
  if (!queue.enqueue(recordWithTimestamp(1700000000001LL))) fail("enqueue-1");
  if (!queue.enqueue(recordWithTimestamp(1700000000002LL))) fail("enqueue-2");
  if (queue.size() != 2) fail("size-2");

  OfflineTelemetryQueue reopened(
    LittleFS,
    "/queue-test.bin",
    "/queue-test.meta"
  );
  if (!reopened.begin()) fail("reopen");
  if (reopened.size() != 2) fail("persisted-size");

  TelemetryRecord first{};
  if (!reopened.peek(first)) fail("peek-1");
  if (first.timestampMs != 1700000000001LL) fail("fifo-1");
  if (!reopened.pop()) fail("pop-1");
  if (!reopened.peek(first)) fail("peek-2");
  if (first.timestampMs != 1700000000002LL) fail("fifo-2");

  Serial.println("QUEUE_SELF_TEST_PASS");
}

void loop() {}
