const assert = require('node:assert');
const { createSafeNestServer } = require('./server');

async function runTests() {
  const server = createSafeNestServer();
  await new Promise((resolve) => server.listen(0, resolve));
  const port = server.address().port;
  const baseUrl = `http://127.0.0.1:${port}`;

  try {
    // 1. Health check
    const healthRes = await fetch(`${baseUrl}/api/health`);
    assert.strictEqual(healthRes.status, 200);
    const healthJson = await healthRes.json();
    assert.strictEqual(healthJson.status, 'ok');

    // 2. Missing family returns 404
    const missingRes = await fetch(`${baseUrl}/api/family/999999`);
    assert.strictEqual(missingRes.status, 404);

    // 3. PUT & GET family state sync
    const sampleState = {
      childName: 'Aarav',
      activeSos: { id: 'sos1', active: true },
      currentLocation: { latitude: 28.6139, longitude: 77.209 },
    };
    const putRes = await fetch(`${baseUrl}/api/family/482910`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(sampleState),
    });
    assert.strictEqual(putRes.status, 200);

    const getRes = await fetch(`${baseUrl}/api/family/482910`);
    assert.strictEqual(getRes.status, 200);
    const synced = await getRes.json();
    assert.strictEqual(synced.childName, 'Aarav');
    assert.strictEqual(synced.familyCode, '482910');
    assert.strictEqual(synced.activeSos.active, true);

    console.log('All backend sync tests passed.');
  } finally {
    server.close();
  }
}

runTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
