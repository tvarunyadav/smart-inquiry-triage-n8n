# Smart Inquiry Triage & Auto-Drafter (n8n)

A **human-in-the-loop** customer support triage and email auto-drafting workflow built with **n8n**, **Gemini 3.5 Flash Lite**, **JavaScript**, and **Gmail OAuth2**.

Instead of auto-sending AI-generated emails directly to customers, this workflow classifies incoming support form submissions, routes them to specialized drafting prompts (`Technical`, `Billing`, or `General`), normalizes the output into a unified 5-field JSON payload, and saves a ready-to-review draft in Gmail.

> **Demo Video (60–90s):** _[Demo video link coming soon]_

---

## Workflow Architecture

![Workflow Architecture](assets/workflow.png)

### End-to-End Flow

1. **On form submission (`n8n-nodes-base.formTrigger`)** — Captures `Name`, `Email`, and `Message` from a customer support form.
2. **Classify Inquiry (`@n8n/n8n-nodes-langchain.googleGemini`)** — Uses **Gemini 3.5 Flash Lite** to classify the inquiry into `category` (`Technical` | `Billing` | `General`), `urgency` (`High` | `Normal`), and a one-sentence `summary`. Configured with **auto-retry on transient errors (e.g., 503)** (`retryOnFail: true`, `waitBetweenTries: 2000` ms).
3. **Code in JavaScript (`n8n-nodes-base.code`)** — Safely parses Gemini's raw text response by stripping markdown code fences and wrapping `JSON.parse` in a `try/catch` block. On parse failure, it gracefully falls back to `category: "General"` and `urgency: "Normal"` for manual review.
4. **Switch (`n8n-nodes-base.switch`)** — Routes the item to one of three specialized branches:
   - `Technical` → **Draft Technical Reply**
   - `Billing` → **Draft Billing Reply**
   - `General` (fallback) → **Draft General Reply**
5. **Specialized Reply Drafters (`@n8n/n8n-nodes-langchain.googleGemini`)** — Each branch uses **Gemini 3.5 Flash Lite** with role-specific guidelines and **auto-retry** (`retryOnFail: true`, `waitBetweenTries: 2000` ms) to draft a concise, empathetic reply under 150 words.
6. **Edit Fields (`n8n-nodes-base.set`)** — Converges all three branches into a single unified 5-field JSON structure.
7. **Create a draft (`n8n-nodes-base.gmail`)** — Saves a Gmail draft via **Gmail OAuth2** addressed to `customer_email` with subject `Re: Your <category> Support Request (<urgency> Priority)` for human review before sending.

---

## Unified 5-Field JSON Output (`Edit Fields`)

```json
{
  "customer_name": "Arjun",
  "customer_email": "arjun@example.com",
  "category": "Billing",
  "urgency": "High",
  "draft_reply": "Subject: Urgent: Duplicate Charge & Dashboard Access\n\nHi Arjun,\n\nI sincerely apologize for the duplicate charge on your monthly plan and the trouble accessing your dashboard. We are prioritizing your case right away to verify and refund the extra charge and restore your access.\n\nTo help us speed up verification, could you please share the transaction ID or the last 4 digits of the payment method used? (Please never share full card numbers or passwords.)\n\nBest regards,\nSupport Team"
}
```

---

## Quick Start

### Prerequisites

- **Node.js** (v18+ recommended, with `npx`)
- A free **Google Gemini API** key (Google AI Studio)
- A **Google Cloud** project with the **Gmail API** enabled and OAuth2 credentials

### 1. Launch n8n

- **Windows (one-click):** Double-click [`start-n8n.bat`](start-n8n.bat). This sets `N8N_USER_FOLDER=D:\n8n-triage`, opens `http://localhost:5678` in your default browser, and runs `npx n8n`.
- **Other OS / manual:** Run `npx n8n` and open `http://localhost:5678`.

### 2. Import the Workflow

1. In n8n, open **Workflows** → **Add workflow** → **Import from File...** and select [`workflow.json`](workflow.json).
2. Reconnect your credentials in the workflow nodes:
   - **Google Gemini(PaLM) Api**: Add your free Gemini API key and attach it to `Classify Inquiry`, `Draft Technical Reply`, `Draft Billing Reply`, and `Draft General Reply`.
   - **Gmail OAuth2**: Configure your OAuth2 client in Google Cloud Console with the authorized redirect URI:
     ```
     http://localhost:5678/rest/oauth2-credential/callback
     ```
     Then sign in and attach the credential to the `Create a draft` node.
3. Click **Execute workflow** (or open the Form Trigger test URL) to run with the pinned sample inquiry or submit a live test.

---

## Tech Stack

- **Workflow Orchestration:** [n8n](https://n8n.io/) (`npx n8n`)
- **LLM:** Google **Gemini 3.5 Flash Lite** (`models/gemini-3.5-flash-lite`)
- **Data Transformation & Resilience:** JavaScript (`Code` node safe JSON parsing + `retryOnFail` on 503/transient errors)
- **Routing & Normalization:** n8n `Switch` and `Edit Fields` (`Set`) nodes
- **Email Integration:** Gmail API via OAuth2 (`Create a draft`)
