# Data sources

Everything here is published by others. The repo holds only this list and the
scripts that download and process the sources, never their text.

## AI coach knowledge base

Research papers from PubMed Central, downloaded through the NCBI E-utilities API
on 2026-12-15. `coach/src/coach/sources.py` refuses a paper that isn't CC BY.

| Authors | Paper | Licence |
|---|---|---|
| Tajik et al., 2025 | [Muscle synergy analysis during badminton forehand overhead smash: integrating electromyography and musculoskeletal modeling](https://pmc.ncbi.nlm.nih.gov/articles/PMC12170632/) | CC BY |
| Barnamehei et al., 2018 | [Upper Limb Neuromuscular Activities and Synergies Comparison between Elite and Nonelite Athletics in Badminton Overhead Forehand Smash](https://pmc.ncbi.nlm.nih.gov/articles/PMC6317092/) | CC BY |
| Towler et al., 2023 | [Effects of racket moment of inertia on racket head speed, impact location and shuttlecock speed during the badminton smash](https://pmc.ncbi.nlm.nih.gov/articles/PMC10462755/) | CC BY |
| Matsunaga et al., 2018 | [Comparison of Modular Control during Smash Shot between Advanced and Beginner Badminton Players](https://pmc.ncbi.nlm.nih.gov/articles/PMC6020659/) | CC BY |
| Yeap et al., 2025 | [Knee Abduction Angles and Landing Kinematics in Badminton Jump Smash: A Study of ACL Injury Risk Factors](https://pmc.ncbi.nlm.nih.gov/articles/PMC12024612/) | CC BY |
| Wang et al., 2026 | [Synergistic effects of physical-mental mixed fatigue on badminton forehand smash performance](https://pmc.ncbi.nlm.nih.gov/articles/PMC12935304/) | CC BY |
| Kshirsagar et al., 2026 | [Correlation Between Shoulder and Wrist Muscle Flexibility, Hand Muscle Strength, and Smash Accuracy in Sub-elite Badminton Players](https://pmc.ncbi.nlm.nih.gov/articles/PMC13600127/) | CC BY |
| He et al., 2025 | [Impact of unanticipated and backhand area smash landing on the lower limb biomechanics of female badminton players](https://pmc.ncbi.nlm.nih.gov/articles/PMC12162505/) | CC BY |
| Cui et al., 2022 | [Biomechanical Analysis on Skilled Badminton Players during Take-Off Phase in Forehand Overhead Strokes: A Pilot Study](https://pmc.ncbi.nlm.nih.gov/articles/PMC9598458/) | CC BY |
| Zhao et al., 2019 | [A Biomechanical Analysis of Lower Limb Movement on the Backcourt Forehand Clear Stroke among Badminton Players of Different Levels](https://pmc.ncbi.nlm.nih.gov/articles/PMC6348812/) | CC BY |
| Parimi et al., 2024 | [The Effect of Internal and external imagery on learning badminton long serve skill: The role of visual and audiovisual imagery](https://pmc.ncbi.nlm.nih.gov/articles/PMC11412531/) | CC BY |
| Gao et al., 2026 | [Effects of progressive temporal-occlusion training on early anticipation of forehand drop-shot direction in badminton under temporal information constraints](https://pmc.ncbi.nlm.nih.gov/articles/PMC13751483/) | CC BY |
| Lam et al., 2020 | [Biomechanics of lower limb in badminton lunge: a systematic scoping review](https://pmc.ncbi.nlm.nih.gov/articles/PMC7648456/) | CC BY |
| Wang et al., 2024 | [Biomechanical Effects of the Badminton Split-Step on Forecourt Lunging Footwork](https://pmc.ncbi.nlm.nih.gov/articles/PMC11117488/) | CC BY |
| Lam et al., 2018 | [Understanding the impact loading characteristics of a badminton lunge among badminton players](https://pmc.ncbi.nlm.nih.gov/articles/PMC6185854/) | CC BY |
| Safavi et al., 2023 | [Comparison of mechanical energy transfer during right-forward lunge between female amateur and professional badminton players](https://pmc.ncbi.nlm.nih.gov/articles/PMC10538021/) | CC BY |
| Du et al., 2023 | [The Effect of Fatigue on Postural Control and Biomechanical Characteristic of Lunge in Badminton Players](https://pmc.ncbi.nlm.nih.gov/articles/PMC10045116/) | CC BY |
| Shishido et al., 2026 | [Indicator analysis of the footwork in the world's top badminton athletes based on markerless motion measurement](https://pmc.ncbi.nlm.nih.gov/articles/PMC13083079/) | CC BY |
| Malwanage et al., 2022 | [Effect of balance training on footwork performance in badminton: An interventional study](https://pmc.ncbi.nlm.nih.gov/articles/PMC9671355/) | CC BY |
| Sheng et al., 2022 | [The Influence of Technical and Contextual Variables of the Last Stroke on Point Outcome in Men’s and Women’s Singles Badminton](https://pmc.ncbi.nlm.nih.gov/articles/PMC8784413/) | CC BY |
| Chua et al., 2021 | [Effectiveness of On-Court Resistive Warm-Ups on Change of Direction Speed and Smash Velocity during a Simulated Badminton Match Play in Well-Trained Players](https://pmc.ncbi.nlm.nih.gov/articles/PMC8544594/) | CC BY |

## Models

| Model | Use | Licence |
|---|---|---|
| [BAAI/bge-small-en-v1.5](https://huggingface.co/BAAI/bge-small-en-v1.5) | Text embeddings for the AI coach | MIT |
