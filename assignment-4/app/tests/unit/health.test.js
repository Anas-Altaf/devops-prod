/**
 * Unit tests for health check endpoint
 * Tests: status code, response format
 */

const request = require('supertest');
const app = require('../../server');
const { expect } = require('chai');

describe('GET /health', () => {
    it('should return 200 OK', async () => {
        const res = await request(app)
            .get('/health')
            .expect(200);

        expect(res.body).to.have.property('status');
        expect(res.body.status).to.equal('healthy');
    });

    it('should include timestamp', async () => {
        const res = await request(app)
            .get('/health')
            .expect(200);

        expect(res.body).to.have.property('timestamp');
        expect(new Date(res.body.timestamp)).to.be.instanceOf(Date);
    });

    it('should include uptime', async () => {
        const res = await request(app)
            .get('/health')
            .expect(200);

        expect(res.body).to.have.property('uptime');
        expect(res.body.uptime).to.be.a('number');
    });
});

describe('GET /api/info', () => {
    it('should return 200 OK', async () => {
        const res = await request(app)
            .get('/api/info')
            .expect(200);

        expect(res.body).to.have.property('app');
        expect(res.body.app).to.equal('devops-assignment-4');
    });

    it('should include version', async () => {
        const res = await request(app)
            .get('/api/info')
            .expect(200);

        expect(res.body).to.have.property('version');
    });

    it('should include environment', async () => {
        const res = await request(app)
            .get('/api/info')
            .expect(200);

        expect(res.body).to.have.property('environment');
    });
});

describe('GET /ready', () => {
    it('should return ready status', async () => {
        const res = await request(app)
            .get('/ready')
            .expect(200);

        expect(res.body).to.deep.equal({ ready: true });
    });
});
