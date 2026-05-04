/**
 * Additional unit tests for endpoint coverage
 * Tests: response formats, HTTP methods
 */

const request = require('supertest');
const app = require('../../server');
const { expect } = require('chai');

describe('REST Endpoints - Additional Coverage', () => {
    it('health endpoint should return JSON', async () => {
        const res = await request(app)
            .get('/health')
            .expect('Content-Type', /json/);
    });

    it('info endpoint should return JSON', async () => {
        const res = await request(app)
            .get('/api/info')
            .expect('Content-Type', /json/);
    });

    it('should not accept POST on health endpoint', async () => {
        const res = await request(app)
            .post('/health');

        expect([404, 405]).to.include(res.status);
    });

    it('should handle missing routes gracefully', async () => {
        const res = await request(app)
            .get('/api/unknown');

        expect(res.status).to.equal(404);
        expect(res.body).to.have.property('error');
    });
});
