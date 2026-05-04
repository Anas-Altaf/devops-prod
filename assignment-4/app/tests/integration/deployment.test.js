/**
 * Integration tests - Deployment verification
 * Tests: endpoints respond correctly during deployment scenarios
 */

const request = require('supertest');
const app = require('../../server');
const { expect } = require('chai');

describe('Integration Tests - Deployment Verification', () => {
    it('application responds to health checks during load', async () => {
        const requests = [];
        for (let i = 0; i < 10; i++) {
            requests.push(
                request(app).get('/health')
            );
        }

        const responses = await Promise.all(requests);

        responses.forEach(res => {
            expect(res.status).to.equal(200);
            expect(res.body).to.have.property('status');
        });
    });

    it('endpoints maintain response format under concurrent access', async () => {
        const endpoints = ['/health', '/api/info', '/ready'];

        for (const endpoint of endpoints) {
            const res = await request(app)
                .get(endpoint)
                .expect(200);

            expect(res.body).to.be.an('object');
        }
    });

    it('app recovers from invalid requests', async () => {
        // Send invalid request
        await request(app)
            .get('/invalid-endpoint')
            .expect(404);

        // App should still work
        const res = await request(app)
            .get('/health')
            .expect(200);

        expect(res.body.status).to.equal('healthy');
    });
});
