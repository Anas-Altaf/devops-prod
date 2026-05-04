/**
 * Unit tests for error handling
 * Tests: 404 responses, error middleware
 */

const request = require('supertest');
const app = require('../../server');
const { expect } = require('chai');

describe('Error Handling', () => {
    it('should return 404 for non-existent routes', async () => {
        const res = await request(app)
            .get('/nonexistent')
            .expect(404);

        expect(res.body).to.have.property('error');
        expect(res.body.error).to.equal('Not Found');
    });

    it('should return 404 for POST to non-existent route', async () => {
        const res = await request(app)
            .post('/invalid')
            .expect(404);

        expect(res.body).to.have.property('error');
    });

    it('should reject invalid JSON', async () => {
        const res = await request(app)
            .post('/api/data')
            .send('invalid json')
            .set('Content-Type', 'application/json')
            .expect(400);
    });
});
