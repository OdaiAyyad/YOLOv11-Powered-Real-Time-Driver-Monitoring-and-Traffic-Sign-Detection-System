# Independent re-run of the project on a second machine

Date: 2026-12-09. Run by Odai Ayyad on his own laptop, from a fresh environment and freshly downloaded weights.
Every number below comes from a real run; the raw files are next to this one (`*_metrics.json`, `*_per_class.csv`).

## Setup used
| | |
|---|---|
| GPU | NVIDIA GeForce GTX 1650, 4 GB |
| CPU / RAM | Intel Core i5-10300H, 23.8 GB |
| OS | Windows 11 |
| Python | 3.11.18 (conda-forge environment) |
| Libraries | exactly the versions in `requirements.txt`: ultralytics 8.4.182, torch 2.14.1 (CUDA 12.6 build), torchvision 0.29.1 |
| Weights | `tsd_yolo11m.pt`, `dms_yolo11l.pt` from the GitHub release (the TSD file is byte-identical, same SHA-256, to the one trained earlier) |

## Result 1: the published accuracy reproduces
Test split, `src/evaluate.py --device 0 --batch 8`.

| | TSD (traffic signs) | DMS (driver monitoring) |
|---|---|---|
| Test images / objects | 638 / 770 | 1,538 / 3,076 |
| Precision | 0.935 | 0.914 |
| Recall | 0.931 | 0.853 |
| mAP50 | **0.961** | **0.909** |
| mAP50-95 | **0.822** | **0.676** |
| Published (README) | 0.935 / 0.931 / 0.961 / 0.822 | 0.914 / 0.852 / 0.909 / 0.676 |

TSD matches exactly. DMS matches except recall, 0.853 vs 0.852 (a difference of 0.001, at the rounding level). The accuracy numbers are properties of the model and the data, so they should not change with the hardware.

## Result 2: speed on a consumer GPU (the speed numbers do depend on hardware)
| | Value |
|---|---|
| TSD model inference, evaluation run | 45.6 ms/image (GTX 1650) |
| DMS model inference, evaluation run | 47.9 ms/image (GTX 1650) |
| TSD live pipeline on a 866-frame road video | **8.6 FPS end-to-end**, mean model time 89.4 ms/frame |

The live figure is lower than the evaluation figure because the pipeline also reads and decodes the video, runs the alert rules, draws the boxes and writes the output file.
Do NOT compare these with the README speed table (T4 GPU 10.6 ms, i5-10210U CPU 662 ms): those were measured on different hardware with different settings. The honest statement is: it runs at 8.6 FPS, with the whole pipeline, on a 4 GB laptop GPU.

DMS live pipeline: a 300-frame clip made from random test images (the app has no driver video yet), `detect.py --task dms`: **10.4 FPS end-to-end**, mean model time 74.0 ms/frame. Because the frames are unrelated images, this measures speed only, not the timing-based alerts.

## Result 3: alert behaviour on a real video
`TSD.avi`, 866 frames (a video downloaded from the internet, licence unknown, so none of its frames are published): the red-light alert fired about once every 10 s (the configured cooldown); a green light was labelled Green Light (0.86), and later the red lamp was labelled Red Light (0.91). Speech was muted for this run.

Public demo (2026-12-10): a CC0 video from Wikimedia Commons, [FFM Münchener Straße, Grünschaltung Auto- und Straßenbahnampel](https://commons.wikimedia.org/wiki/File:FFM_-_M%C3%BCnchener_Stra%C3%9Fe,_Gr%C3%BCnschaltung_Auto-_und_Stra%C3%9Fenbahnampel.webm), 161 frames, same GPU: the car light was read as Red Light, then Green Light (`video-frames/`); 8.8 FPS end-to-end, mean model time 31.8 ms/frame. Limit: the model also boxes the tram signal beside it, a signal type that is not in its classes.

DMS, single test images through the real app: a cigarette image gave `Cigarette 0.65` and a phone image gave `Phone 0.87`, both correct. One frame is shorter than the minimum alert duration, so no spoken alert fires, as the rules intend.

## Dataset check (`scripts/inspect_dataset.py`)
My copy of the datasets differs a little from the counts in the README:

| | TSD (mine / README) | DMS (mine / README) |
|---|---|---|
| Train | 3,538 / 3,479 | 5,957 / 5,979 |
| Valid | 801 / 801 | 2,389 / 2,399 |
| Test | 638 / 637 | 1,538 / 1,538 |

Probably a slightly different Roboflow export version. It does not change the conclusions, but the README counts should be double-checked against the version that was actually used for training.

TSD leakage, confirmed on my copy: 128 of 136 test sign tracks also appear in training (GTSRB frames), 64 source-image names are shared between train and test, and 37 files are byte-identical between train and test. So the TSD test score (0.961) is optimistic; a clean evaluation would split by physical sign. The sample prediction images from the evaluation show the effect (tiny, blurry, near-identical crops of the same signs); they are not included here because the dataset licences are unconfirmed.

## Weakest classes (honest limits)
- TSD: Red Light mAP50 0.838 with recall 0.681; Green Light 0.902; Speed Limit 110 recall 0.905 (21 test objects). Speed Limit 10 has 19 training and 3 test objects, so its 0.995 mAP50 is not reliable.
- DMS: Cigarette recall 0.743 (mAP50 0.825); Closed Eye recall 0.745.

## Files
- `tsd_test_metrics.json`, `dms_test_metrics.json`: overall scores, speed, environment.
- `tsd_test_per_class.csv`, `dms_test_per_class.csv`: per-class precision, recall, mAP.
- `figures/`: normalized confusion matrices, precision-recall and F1 curves.
- `tsd-demo.webp`: the annotated CC0 video, animated (FPS overlay cropped out).
- `video-frames/`: frames from the annotated CC0 video.

## Reproduce
```
python -m unittest discover -s tests -v          # Ran 10 tests, OK
python src/evaluate.py --task tsd --device 0 --batch 8 --out my-verification
python src/evaluate.py --task dms --device 0 --batch 8 --out my-verification
python src/detect.py --task tsd --source traffic-light-cc0.webm --device 0 --mute --no-show --save
```
