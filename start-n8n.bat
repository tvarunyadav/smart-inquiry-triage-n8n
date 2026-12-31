@echo off
set N8N_USER_FOLDER=D:\n8n-triage
echo Starting n8n with N8N_USER_FOLDER=%N8N_USER_FOLDER%...
start "" http://localhost:5678
npx n8n
