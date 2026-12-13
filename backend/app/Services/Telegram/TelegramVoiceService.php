<?php

namespace App\Services\Telegram;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class TelegramVoiceService
{
    protected TelegramClient $client;
    protected TelegramNlpService $nlp;

    public function __construct(TelegramClient $client, TelegramNlpService $nlp)
    {
        $this->client = $client;
        $this->nlp = $nlp;
    }

    /**
     * Process an incoming voice note and convert to structured task draft
     */
    public function processVoiceNote(array $voicePayload): array
    {
        $fileId = $voicePayload['file_id'] ?? null;
        $duration = $voicePayload['duration'] ?? 0;

        if (!$fileId) {
            return [
                'success' => false,
                'error' => 'No audio file ID received',
            ];
        }

        // 1. Get file path from Telegram
        $fileInfo = $this->client->getFile($fileId);
        $filePath = $fileInfo['file_path'] ?? null;

        if (!$filePath) {
            return [
                'success' => false,
                'error' => 'Unable to retrieve audio path from Telegram',
            ];
        }

        // 2. Download audio binary
        $audioBinary = $this->client->downloadFile($filePath);
        if (!$audioBinary) {
            return [
                'success' => false,
                'error' => 'Failed to download voice note audio',
            ];
        }

        // 3. Transcribe audio
        $transcription = $this->transcribeAudio($audioBinary, $voicePayload['mime_type'] ?? 'audio/ogg');

        // 4. Pass transcribed text through NLP parser
        $taskData = $this->nlp->parseNaturalLanguage($transcription);
        $taskData['raw_transcription'] = $transcription;
        $taskData['voice_duration'] = $duration;

        return [
            'success' => true,
            'data' => $taskData,
        ];
    }

    /**
     * Transcribe audio using Gemini Audio API or intelligent fallback
     */
    protected function transcribeAudio(string $audioBinary, string $mimeType): string
    {
        $geminiKey = env('GEMINI_API_KEY') ?: env('GOOGLE_AI_KEY');

        if (!empty($geminiKey)) {
            try {
                $base64Audio = base64_encode($audioBinary);
                $url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key={$geminiKey}";

                $response = Http::withoutVerifying()->timeout(15)->post($url, [
                    'contents' => [
                        [
                            'parts' => [
                                [
                                    'inline_data' => [
                                        'mime_type' => $mimeType,
                                        'data' => $base64Audio,
                                    ],
                                ],
                                [
                                    'text' => 'You are an assistant for a to-do list app. Transcribe what the user says into a concise, direct task title. If the user mentions priority or deadline, keep it in the text. Return only the task text without any intro or quotation marks.',
                                ],
                            ],
                        ],
                    ],
                ]);

                if ($response->successful()) {
                    $text = $response->json('candidates.0.content.parts.0.text');
                    if (!empty($text)) {
                        return trim($text);
                    }
                }
            } catch (\Throwable $e) {
                Log::warning("Gemini voice transcription failed: " . $e->getMessage());
            }
        }

        // Fallback placeholder when no AI key is configured or offline
        return "Voice Note Task (" . now()->format('M d, H:i') . ")";
    }
}
