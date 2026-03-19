#include <stdio.h>
#include <stdlib.h>

#include "patch_funcs.h"
#include "raylib.h"

int DoPatch(FILE* fileForPatch)
{
    if (fileForPatch == NULL)
    {
        printf("Error: fileForPatch == NULL\n");
        return 1;
    }

    char newByte = 1;
    fseek(fileForPatch, 0x00C9, SEEK_SET);
    fwrite(&newByte, 1, 1, fileForPatch);

    return 0;
}

void ShowImage()
{
    Image image = LoadImage("image.png");

    int newWidth = image.width / 2;
    int newHeight = image.height / 2;

    InitWindow(newWidth, newHeight, "Пропатчено");

    Texture2D photo = LoadTextureFromImage(image);

    UnloadImage(image);

    InitAudioDevice();
    Music tada = LoadMusicStream("tada.mp3");
    tada.looping = false;
    PlayMusicStream(tada);

    const int frameCount = 300;
    int frame = 1;

    Texture2D videoFrame = LoadTexture("frames/frame_0001.png");

    const float frameDelay = 1.0f / 40.0f; // скорость 40 кадров/сек
    float frameTimer = 0.0f;

    SetTargetFPS(60);

    // Основной цикл программы
    while (!WindowShouldClose())
    {
        UpdateMusicStream(tada);
        float dt = GetFrameTime(); // время с прошлого кадра
        frameTimer += dt;

        // Меняем кадр только если прошло достаточно времени
        if (frameTimer >= frameDelay)
        {
            frameTimer = 0.0f;

            UnloadTexture(videoFrame);

            char filename[64];
            snprintf(filename, 63, "frames/frame_%04d.png", frame);
            videoFrame = LoadTexture(filename);

            frame++;
            if (frame > frameCount) frame = 1;  // зацикливание
        }

        BeginDrawing();

        ClearBackground(RAYWHITE);

        // Отображение фотографии
        DrawTextureEx(photo, (Vector2){0, 0}, 0.0f, 0.5f, WHITE);

        // Отображение видео
        float videoWidth = newWidth / 1.35f;
        float videoHeight = newHeight / 4.0f;
        float videoX = (newWidth - videoWidth) / 2;
        float videoY = newHeight * 2.0f / 3.0f - 56;

        DrawTextureEx(videoFrame, (Vector2){videoX, videoY}, 0.0f,
                      videoWidth / videoFrame.width, WHITE);

        EndDrawing();
    }

    UnloadTexture(videoFrame);
    UnloadMusicStream(tada);
    CloseAudioDevice();
    UnloadTexture(photo);

    CloseWindow();

}

