/**
 * Sample Node.js/Express application for DevOps Assignment 4
 * Features:
 * - Health check endpoint (/health)
 * - REST API endpoint (GET /api/info)
 * - Request logging middleware
 */

const express = require('express');
const app = express();

const PORT = process.env.PORT || 3000;

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Request logging
app.use((req, res, next) => {
    console.log(`[${new Date().toISOString()}] ${req.method} ${req.path}`);
    next();
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.status(200).json({
        status: 'healthy',
        timestamp: new Date().toISOString(),
        uptime: process.uptime()
    });
});

// Info endpoint
app.get('/api/info', (req, res) => {
    res.status(200).json({
        app: 'devops-assignment-4',
        version: '1.0.0',
        environment: process.env.NODE_ENV || 'development',
        git_sha: process.env.GIT_SHA || 'unknown'
    });
});

// Ready endpoint (used for deployment verification)
app.get('/ready', (req, res) => {
    res.status(200).json({ ready: true });
});

// Error handling
app.use((err, req, res, next) => {
    console.error('Error:', err);
    res.status(500).json({
        error: 'Internal Server Error',
        message: process.env.NODE_ENV === 'development' ? err.message : undefined
    });
});

// 404 handler
app.use((req, res) => {
    res.status(404).json({ error: 'Not Found' });
});

// Start server
const server = app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`Health check: http://localhost:${PORT}/health`);
    console.log(`Info: http://localhost:${PORT}/api/info`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
    console.log('SIGTERM received, shutting down gracefully...');
    server.close(() => {
        console.log('Server closed');
        process.exit(0);
    });
});

module.exports = app;
