#include <stdio.h>

#include "patch_funcs.h"

int main()
{
    FILE* fileForPatch = fopen("../password1.COM", "r+b");
    int result = DoPatch(fileForPatch);

    if (result == 0)
    {
        printf("Patch is successful!\n");
    }
    else
    {
        printf("Something went wrong!\n");
    }

    fclose(fileForPatch);

    ShowImage();

    return 0;
}
