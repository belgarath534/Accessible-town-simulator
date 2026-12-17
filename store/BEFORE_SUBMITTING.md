# Before submitting to the App Store (planned January or February)

Go through this list before running the submit step with SUBMIT=yes.

1. **Switch on the support contact form.** The support page at
   https://accessible-town-simulator.leonardomachado39137.workers.dev/support
   has a contact form that posts messages to a private Discord channel. It
   stays off until the webhook is added:
   - In Discord: make a private channel (for example #game-feedback), open
     Edit Channel, then Integrations, then Webhooks, then New Webhook, then
     Copy Webhook URL.
   - In GitHub, in the **websites** repo: Settings, then Secrets and
     variables, then Actions, then New repository secret. Name it
     `DISCORD_WEBHOOK` and paste the link.
   - Re-run "Publish to Cloudflare" in the websites repo, then send a test
     message from the support page.
2. Pick the Haunted Village song (Ghost Dance is in for now).
3. Play one last TestFlight build in every world.
