# Stroke classifier results

Written by `python -m strokes.train`. 3604 clips of
6 players the model never saw.

Macro-F1 (the average over the 8 classes):

| Condition | Random Forest | 1D-CNN |
|---|---|---|
| Labelled hit, full frame rate | 0.73 | 0.81 |
| Hit found from the wrist, full frame rate | 0.66 | 0.78 |
| Hit found from the wrist, 15 FPS | 0.66 | 0.77 |
| Hit found from the wrist, 10 FPS | 0.66 | 0.77 |

1D-CNN at 15 FPS with the hit found from the wrist, which is how the app works:

| Stroke | F1 | Clips |
|---|---|---|
| smash | 0.79 | 444 |
| clear | 0.69 | 298 |
| drop | 0.69 | 262 |
| netShot | 0.82 | 955 |
| lift | 0.83 | 843 |
| drive | 0.50 | 152 |
| serve | 0.93 | 208 |
| idle | 0.93 | 442 |

With a minimum confidence of 0.55 the app names 87% of the clips and is right in 86% of those.

![Confusion matrix](confusion_matrix.png)
