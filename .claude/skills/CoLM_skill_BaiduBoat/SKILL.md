---
name: CoLM_skill_BaiduBoat
description: Run the Common Land Model (CoLM) on the BaiduBoat HPC cluster via interactive Q&A. Auto-creates cases, compiles code, submits to LSF, monitors jobs, and pushes results to GitHub.
---

# CoLM BaiduBoat Skill

Automate CoLM simulations on the BaiduBoat server (211.66.130.146) at Sun Yat-sen University.
This skill guides the user through configuration, then executes the full workflow:
**case creation → compilation → surface data → initialization → model run → GitHub upload**.

## Important Paths

| Path | Description |
|------|-------------|
| `COLM_ROOT` | `/share/home/dq119/LandModelingPractice/students/2025/liuhb/CoLM202X/CoLM2024_RoughnessLength` |
| `SCRIPTS` | `$COLM_ROOT/run/scripts` |
| `MACHINE_CONFIG` | `$COLM_ROOT/run/scripts/machine.config` |
| `RAW_DATA` | `/share/home/dq013/zhwei/colm/data/CCoLMrawdata/` |
| `RUNTIME_DATA` | `/share/home/dq013/zhwei/colm/data/CoLMruntime/` |
| `FORCING_DATA` | `/share/home/dq013/zhwei/colm/data/CoLM_Forcing/` |
| `INTEL_ENV` | `source /share/home/dq089/soft/intel-env` |
| `GNU_ENV` | `source /share/home/dq089/soft/gnu-env` |
| `GIT_REMOTE` | `git@github-liumaomao:LiuMaoMao123/CoLM202X_RoughnessLength.git` |
| `SKILL_DIR` | `.claude/skills/CoLM_skill_BaiduBoat` |

---

## Stage 0: Environment Detection & Setup

### 0.1 Detect where we are

Check if we are already on BaiduBoat:
```bash
[ -d /share/home/ ] && echo "ON_BAIDUBOAT" || echo "REMOTE"
```

If **ON_BAIDUBOAT**: proceed directly to Stage 0.2.

If **REMOTE**: inform the user that we need SSH access to BaiduBoat. The SSH command is:
```bash
ssh dq119@211.66.130.146
```
Once connected, continue with Stage 0.2.

### 0.2 Setup machine.config

Run the helper script to generate `machine.config`:
```bash
bash .claude/skills/CoLM_skill_BaiduBoat/setup_env.sh
```

This creates `$COLM_ROOT/run/scripts/machine.config` with all required paths and LSF resource settings.

Verify it exists:
```bash
cat $COLM_ROOT/run/scripts/machine.config | head -5
```

---

## Stage 1: Interactive Q&A — Gather Configuration

**IMPORTANT**: Ask questions round by round. After each round, confirm the user's answers before moving on.
Use `AskUserQuestion` tool for multiple-choice questions where applicable. For open-ended values (years, coordinates), ask inline.

### Round 1: Simulation Type

Ask the user to choose the simulation type:

> **What type of simulation do you want to run?**
> 1. **Predefined config** (quick start) — use a tested configuration
> 2. **Global gridded** — global lat-lon grid
> 3. **Regional** — custom domain with lat/lon boundaries
> 4. **Single point** — flux tower site simulation

### Round 2: Grid & Land Cover Configuration

**If Round 1 = 1 (Predefined config):**

Available predefined configs:
- `Global_Grid_50km_PFT_VG` — 0.5°, PFT subgrid, van Genuchten (default)
- `Global_Grid_50km_USGS_VG` — 0.5°, USGS land cover, van Genuchten
- `Global_Grid_50km_IGBP_VG` — 0.5°, IGBP land cover, van Genuchten
- `Global_Grid_2x2_PFT_VG_BGC` — 2.5°×1.875°, PFT, BGC enabled
- `Global_Grid_2x2_PFT_VG_BGC_CROP` — 2.5°×1.875°, PFT, BGC + Crop
- `Global_Grid_2x2_PC_VG_BGC` — 2.5°×1.875°, PC subgrid, BGC
- `Global_Grid_2x2_PFT_VG_BGC-spinup` — BGC with SASU+ND spinup
- `Global_Grid_50km_PFT_VG_CaMa` — 0.5°, PFT, with CaMa-Flood routing
- `RegGuangdong_Grid_10km_PFT_VG_BGC_CROP` — Guangdong 0.1°, BGC+Crop

> Ask: *"Which predefined config?"*

**If Round 1 = 2 or 3 (Global/Regional):**

> Ask:
> - *"Grid resolution?"* → `0.1° (grid_g3600x1800)` | `0.25° (grid_g1440x720)` | `0.5° (grid_g720x360)` | `1° (grid_g360x180)` | `2.5°×1.875° (grid_g144x96)`
> - *"Land cover subgrid type?"* → `PFT` (recommended) | `PC` (Plant Community) | `IGBP` | `USGS`

**If Round 1 = 3 (Regional), also ask:**

> - *"South boundary (latitude, e.g. 20)?"*
> - *"North boundary (latitude, e.g. 26)?"*
> - *"West boundary (longitude, e.g. 105)?"*
> - *"East boundary (longitude, e.g. 120)?"*

Note: for regional simulations, you will need to manually edit the generated namelist to set domain boundaries after case creation.

**If Round 1 = 4 (Single Point):**

> Ask: *"Which site?"* → `US-Ha1` | `US-Whs` | `AU-How` | Custom

For single-point, the forcing dataset is fixed to `POINT`.

### Round 3: Soil Model

Skip if predefined config was chosen.

> Ask: *"Soil hydraulic model?"* → `van Genuchten-Mualem (vg)` — recommended | `Campbell (cb)`

### Round 4: Time Period & Forcing

> Ask:
> - *"Start year?"* (default: 1980)
> - *"End year?"* (default: 2000)
> - *"Forcing dataset?"*

Available forcing datasets: `CRUJRA` (default), `GSWP3`, `ERA5`, `ERA5LAND`, `CLDAS`, `CMFD`, `CRUNCEPV4`, `CRUNCEPV7`

Note: While more forcing namelists exist in `run/forcing/`, the `create_newcase` script only supports the 8 listed above. If the user needs another forcing dataset (e.g. JRA55, WFDE5), explain that they can manually copy the forcing namelist after case creation.

### Round 5: Spinup Scheme

> Ask: *"Spinup scheme?"* → `none` (single run, default) | `nd` (Natural Dynamic, 100-year recycling) | `sasund` (Semi-Analytic + ND, requires BGC)

Note: `sasund` requires BGC to be enabled and forces `endyr = startyr`.

### Round 6: Optional Modules

Skip if predefined config was chosen.

> Ask (multi-select or series of y/n):
> - *"Enable BGC (biogeochemistry)?"* → y/N
> - *"Enable Crop model?"* → y/N (requires BGC)
> - *"Enable Urban model?"* → y/N
> - *"Enable LULCC (land use change)?"* → y/N
> - *"Enable CaMa-Flood (river routing)?"* → y/N

### Round 7: Roughness Length Scheme (Z0M_SCHEME)

This fork supports 6 roughness length parameterizations:

> Ask: *"Roughness length scheme (Z0M_SCHEME)?"*
> - `0` — 2024 scheme (default)
> - `1` — 2014 scheme
> - `2` — CLM3 scheme
> - `3` — CLM4 scheme
> - `4` — CM scheme
> - `5` — Raupach scheme

**Constraint**: If subgrid type is `PC` (Plant Community), only schemes `0` and `5` are supported.

### Round 8: Compiler & Resources

> Ask:
> - *"Compiler?"* → `Intel (ifort)` — recommended | `GNU (gfortran)`
> - *"MPI processes for model run?"* (default: 240)

For reference, BaiduBoat has 48 cores/node. Defaults: mksrf=672 (14 nodes), mkini=48 (1 node), case=240 (5 nodes).

### Round 9: GitHub Upload

> Ask:
> - *"Push results to GitHub after completion?"* → y/N
> - If yes: *"Branch name?"* (default: `case/<CASENAME>_<YYYYMMDD>`)

---

## Stage 2: Configuration Summary & Confirmation

After collecting all answers, present a summary table:

```
╔══════════════════════════════════════════════════════════╗
║              CoLM Simulation Configuration              ║
╠══════════════════════════════════════════════════════════╣
║ Simulation Type : <type>                                ║
║ Case Name       : <casename>                            ║
║ Grid/Resolution : <grid>                                ║
║ Land Cover      : <subgrid>                             ║
║ Soil Model      : <soil>                                ║
║ Time Period     : <startyr>-<endyr>                     ║
║ Forcing         : <forcing>                             ║
║ Spinup          : <spinup>                              ║
║ BGC/Crop/Urban  : <on/off>                              ║
║ CaMa-Flood      : <on/off>                              ║
║ Z0M_SCHEME      : <0-5>                                 ║
║ Compiler        : <intel/gnu>                           ║
║ MPI Procs       : <N>                                   ║
║ GitHub Upload   : <yes/no>                              ║
╚══════════════════════════════════════════════════════════╝
```

**Ask the user to confirm before proceeding.** Do NOT execute anything until confirmed.

---

## Stage 3: Case Creation

### 3.1 Build the create_newcase command

Based on the confirmed configuration, construct the command:

```bash
cd $COLM_ROOT/run/scripts

# For predefined config:
./create_newcase -n <case_path>/<casename> -t <startyr> -e <endyr> -f <forcing> -c <ConfigName>

# For custom config:
./create_newcase -n <case_path>/<casename> -t <startyr> -e <endyr> -f <forcing> \
    -g <gridtype> -s <subgrid> -m <soilmodel> [-b] [-p] [-r] [-l] [-u] [-i <spinup>]
```

**Case path convention**: Use `/share/home/dq119/LandModelingPractice/students/2025/liuhb/CoLM202X/cases/<casename>`.

### 3.2 Execute and verify

Run the command. Expected output: no errors, case directory created with:
- `input_<casename>.nml` — main namelist
- `bld/` — build directory with source code
- `bld/include/define.h` — compile-time configuration
- `bld/include/Makeoptions` — symlink to compiler settings
- `mksrf.submit`, `init.submit`, `case.submit` — LSF job scripts
- `history/`, `restart/`, `landdata/` — output directories

If `create_newcase` fails:
- Check that `machine.config` exists in `$COLM_ROOT/run/scripts/`
- Check that the forcing namelist exists in `$COLM_ROOT/run/forcing/<Forcing>.nml`
- Report the error to the user and ask how to proceed.

---

## Stage 4: Patch define.h for Z0M_SCHEME

The `create_newcase` script generates `define.h` with sections 1–10 only.
The roughness length scheme (section 12 in the original) must be appended.

### 4.1 Read the generated define.h to confirm it lacks Z0M_SCHEME

```bash
grep Z0M_SCHEME <case_path>/<casename>/bld/include/define.h || echo "Z0M_SCHEME not found — needs patching"
```

### 4.2 Append the Z0M_SCHEME definition

```bash
cat >> <case_path>/<casename>/bld/include/define.h << 'EOF'

! 12. Roughness length and zero-plane displacement (z0m & d) scheme:
!     Select one of the following options:
!       0: 2024 (default)
!       1: 2014
!       2: CLM3
!       3: CLM4
!       4: CM
!       5: Raupach
!     Available schemes for LULC_IGBP_PC types: only 2024, Raupach
#define Z0M_SCHEME <N>
EOF
```

Replace `<N>` with the user's chosen Z0M_SCHEME value.

**If subgrid is PC and Z0M_SCHEME is not 0 or 5**, warn the user and default to 0.

---

## Stage 5: Compilation

### 5.1 Source compiler environment

```bash
# For Intel:
source /share/home/dq089/soft/intel-env

# For GNU:
source /share/home/dq089/soft/gnu-env
```

### 5.2 Verify Makeoptions symlink

```bash
ls -la <case_path>/<casename>/bld/include/Makeoptions
```

It should point to `$COLM_ROOT/include/Makeoptions.SYSU-BaiduBoat` (Intel) or `Makeoptions.SYSU-BaiduBoat.gnu` (GNU).

If using GNU compiler, update the symlink:
```bash
ln -sf $COLM_ROOT/include/Makeoptions.SYSU-BaiduBoat.gnu <case_path>/<casename>/bld/include/Makeoptions
```

### 5.3 Compile

```bash
cd <case_path>/<casename>/bld
make clean 2>/dev/null
make -j 4 2>&1 | tail -50
```

**Expected output**: compilation completes without errors. Executables appear in `run/`:
- `run/colm.x`
- `run/mksrfdata.x`
- `run/mkinidata.x`

**Compilation time**: ~5–15 minutes depending on options.

### 5.4 Error handling

| Symptom | Likely cause | Action |
|---------|-------------|--------|
| `mpif90: command not found` | Compiler env not sourced | Re-source the env file |
| `netcdf.mod not found` | Wrong Makeoptions | Check symlink points to BaiduBoat variant |
| Undefined reference errors | Missing libraries | Check LAPACK/BLAS paths in Makeoptions |
| `Error: ...` in Fortran source | Code bug or incompatible flags | Show the first few errors, ask user |

If compilation fails, report the specific errors and ask the user how to proceed.

---

## Stage 6: Run the Model (LSF Job Submission)

### 6.1 Three-phase execution

The model runs in three sequential phases. Each phase depends on the previous one completing successfully.

#### Phase 1: Generate Surface Data (mksrf)

```bash
cd <case_path>/<casename>
bsub < mksrf.submit
```

Capture the Job ID from LSF output (format: `Job <12345> is submitted to queue <normal>`).

#### Phase 2: Initialize (mkini)

Only submit after Phase 1 completes successfully:
```bash
bsub < init.submit
```

#### Phase 3: Run Model (case)

Only submit after Phase 2 completes successfully:
```bash
bsub < case.submit
```

### 6.2 Job Monitoring

Use the following commands to monitor jobs:

```bash
# Check specific job status
bjobs <job_id>

# Check all user jobs
bjobs -u $USER

# Check job details
bjobs -l <job_id>
```

**LSF status codes**:
- `PEND` — Waiting in queue
- `RUN` — Running
- `DONE` — Completed successfully
- `EXIT` — Failed (check log files)

### 6.3 Monitoring strategy

After submitting each job:
1. Report the Job ID to the user
2. Poll every 60 seconds with `bjobs <job_id>`
3. When status changes, report immediately
4. When DONE, check the log file for success markers:

```bash
# For mksrfdata:
grep "Successful in surface data making" <case_path>/<casename>/logmksrfdata

# For mkinidata:
grep "CoLM Initialization Execution Completed" <case_path>/<casename>/logini

# For colm:
grep "CoLM Execution Completed" <case_path>/<casename>/log
```

### 6.4 Error handling

If any phase fails (EXIT status):
1. Show the last 30 lines of the corresponding log file
2. Common issues:
   - **mksrfdata crash**: RAWDATA path wrong or missing raw data files
   - **mkinidata crash**: surface data file (srfdata.nc) not generated correctly
   - **colm crash**: forcing data path wrong, namelist misconfiguration, or physics error
3. Ask the user how to proceed (fix and resubmit, skip, abort)

---

## Stage 7: Post-Run Summary

After all three phases complete successfully:

1. List output files:
```bash
ls -lh <case_path>/<casename>/history/ | head -20
```

2. Report key statistics:
```bash
# Count history files
ls <case_path>/<casename>/history/*.nc 2>/dev/null | wc -l
# Check restart files
ls <case_path>/<casename>/restart/*.nc 2>/dev/null | wc -l
```

3. Present a completion summary to the user.

---

## Stage 8: GitHub Upload (Optional)

Only execute if the user opted for GitHub upload in Round 9.

### 8.1 Prepare the commit

```bash
cd /share/home/dq119/LandModelingPractice/students/2025/liuhb/CoLM202X

# Create branch
BRANCH="case/<casename>_$(date +%Y%m%d_%H%M%S)"
git checkout -b "$BRANCH"
```

### 8.2 Stage important files (NOT bulk output)

Do NOT stage large binary/history/restart files. Only stage:

```bash
git add cases/<casename>/input_<casename>.nml
git add cases/<casename>/bld/include/define.h
git add cases/<casename>/*.submit
git add cases/<casename>/log*
```

### 8.3 Commit and push

```bash
git commit -m "CoLM case: <casename>

Configuration:
- Type: <sim_type>
- Grid: <grid>, Subgrid: <subgrid>
- Period: <startyr>-<endyr>, Forcing: <forcing>
- Z0M_SCHEME: <N>
- Compiler: <compiler>

Co-Authored-By: Claude <noreply@anthropic.com>"

git push origin "$BRANCH"
```

### 8.4 Report

Tell the user the branch name and provide the GitHub URL:
`https://github.com/LiuMaoMao123/CoLM202X_RoughnessLength/tree/<branch_name>`

---

## Appendix A: Quick Reference — create_newcase Options

```
-n  CASENAME          Case path/name (MANDATORY)
-t  STARTYR           Start year (default: 1980)
-e  ENDYR             End year (default: 2000)
-f  FORCING           GSWP3|CRUJRA|CLDAS|CMFD|CRUNCEPV4|CRUNCEPV7|ERA5|ERA5LAND
-i  SPINUP            none|nd|sasund
-c  CONFIG            Predefined config name
-g  GRID              grid_g3600x1800|grid_g1440x720|grid_g720x360|grid_g360x180|grid_g144x96
-s  SUBGRID           usgs|igbp|pft|pc
-m  SOIL              vg|cb
-b                    Enable BGC
-p                    Enable Crop (requires -b)
-r                    Enable CaMa-Flood
-l                    Enable LULCC
-u                    Enable Urban
```

## Appendix B: Quick Reference — Z0M_SCHEME Values

| Value | Scheme | PC Compatible |
|-------|--------|---------------|
| 0 | 2024 (default) | Yes |
| 1 | 2014 | No |
| 2 | CLM3 | No |
| 3 | CLM4 | No |
| 4 | CM | No |
| 5 | Raupach | Yes |

## Appendix C: Quick Reference — Forcing Datasets

| Dataset | Resolution | Period | Temporal |
|---------|-----------|--------|----------|
| CRUJRA | 0.5° | 1901–2022 | 6-hourly |
| GSWP3 | 0.5° | 1950–2014 | 3-hourly |
| ERA5 | 0.25° | 1940–present | hourly |
| ERA5LAND | 0.1° | 1950–present | hourly |
| CLDAS | 0.0625° | 2008–present | hourly |
| CMFD | 0.1° | 1979–2018 | 3-hourly |
| CRUNCEPV4 | 0.5° | 1901–2016 | 6-hourly |
| CRUNCEPV7 | 0.5° | 1901–2016 | 6-hourly |

## Appendix D: Error Recovery Patterns

If the SSH session disconnects mid-workflow:
- The case directory persists on the shared filesystem
- Resume by navigating to the case directory and checking which stage completed
- Re-run `setup_env.sh` if needed, then continue from the incomplete stage

If the user wants to modify a running/existing case:
- Namelist: edit `<case>/input_<casename>.nml` directly
- define.h: edit `<case>/bld/include/define.h` and recompile (`make -j 4`)
- Forcing: edit `<case>/bld/run/<Forcing>.nml`
