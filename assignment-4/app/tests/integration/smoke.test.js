/**
 * Integration tests - Smoke tests
 * Tests: complete request/response cycles, application flow
 */

const request = require('supertest');
const app = require('../../server');
const { expect } = require('chai');

describe('Integration Tests - Smoke', () => {
    it('complete health check flow', async () => {
        // First call
        const res1 = await request(app)
            .get('/health')
            .expect(200);

        const uptime1 = res1.body.uptime;

        // Small delay
        await new Promise(resolve => setTimeout(resolve, 100));

        // Second call - uptime should have increased
        const res2 = await request(app)
            .get('/health')
            .expect(200);

        const uptime2 = res2.body.uptime;

        expect(uptime2).to.be.greaterThan(uptime1);
    });

    it('app info endpoint provides valid data', async () => {
        const res = await request(app)
            .get('/api/info')
            .expect(200);

        expect(res.body).to.have.all.keys(
            'app', 'version', 'environment', 'git_sha'
        );
    });

    it('application is ready for traffic', async () => {
        const res = await request(app)
            .get('/ready')
            .expect(200);

        expect(res.body).to.deep.equal({ ready: true });
    });
});
