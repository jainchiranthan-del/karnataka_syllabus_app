Local LLaMA (LocalAI) quick start

This app can use a local LLaMA-like model by running a LocalAI server (OpenAI-compatible API).
Follow these steps to run a local model and connect the app's Custom provider to it.

1) Install LocalAI (recommended)
- Using Docker (quick):

  docker run --rm -p 8080:8080 -v \\$(pwd)/models:/models ghcr.io/go-skynet/llama.cpp-server:latest \
    --model /models/your-model.bin

- Or see LocalAI docs: https://github.com/go-skynet/LocalAI

2) Download a model
- Download a LLaMA-compatible model (eg. a converted Llama 2 or small GGML model) into a `models/` folder.
- Note: model licensing varies. Llama 2 models are available under Meta's license; check terms before using.

3) Start the server
- Example (if using LocalAI image):
  - Ensure model file at `/models/your-model.bin` in the container.
  - Run the docker command above; server will listen on port 8080.

4) Configure the app
- Open the app, go to Chat → Settings (gear) → Configure Custom Endpoint.
- Set Endpoint URL to `http://localhost:8080/v1/chat/completions` (or `/v1/completions` depending on server).
- Leave token blank unless your server requires auth.
- Select "Use Custom" provider from the settings menu.

5) Test
- Send a message in the chat. The app will post an OpenAI-compatible chat request to LocalAI and display the response.

Troubleshooting
- If you get CORS or network errors in the browser, ensure the server is accessible and running on the same machine.
- If responses are empty, try `/v1/completions` with a `prompt` instead of chat endpoint.

If you'd like, I can add a small script to help run a LocalAI docker container and update the app to show which provider responded. Which would you like me to add next?