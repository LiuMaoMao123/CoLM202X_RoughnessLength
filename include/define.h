! 1. Spatial structure:
!    Select one of the following options.
#undef GRIDBASED
#undef CATCHMENT
#undef UNSTRUCTURED
#define SinglePoint

! 2. Land subgrid type classification:
!    Select one of the following options.
#undef LULC_USGS
#undef LULC_IGBP
#undef LULC_IGBP_PFT
#define LULC_IGBP_PC

! 2.1 3D Urban model (put it temporarily here):
#undef URBAN_MODEL
!    Dependence:  only LULC_IGBP subgrid type for
!    single point URBAN_MODEL right now.
#if (defined URBAN_MODEL && defined SinglePoint)
#define LULC_IGBP
#undef LULC_USGS
#undef LULC_IGBP_PFT
#undef LULC_IGBP_PC
#endif

! 3. If defined, debug information is output.
#define CoLMDEBUG
! 3.1 If defined, range of variables is checked.
#undef RangeCheck
! 3.1 If defined, surface data in vector is mapped to gridded data for checking.
#undef SrfdataDiag

! 4. If defined, MPI parallelization is enabled.
#define USEMPI
!    Conflict: not used when defined SingPoint.
#if (defined SinglePoint)
#undef USEMPI
#endif

! 5. Hydrological process options.
! 5.1 Two soil hydraulic models can be used.
#define   Campbell_SOIL_MODEL
#undef  vanGenuchten_Mualem_SOIL_MODEL
! 5.2 If defined, lateral flow is modeled.
#undef CatchLateralFlow
!    Conflicts :
#ifndef CATCHMENT
#undef CatchLateralFlow
#endif

! 6. If defined, CaMa-Flood model will be used.
#undef CaMa_Flood
#if (defined SinglePoint)
#undef CaMa_Flood
#endif


! 7. If defined, BGC model is used.
#undef BGC

!    Conflicts :  only used when LULC_IGBP_PFT is defined.
#ifndef LULC_IGBP_PFT
#ifndef LULC_IGBP_PC
#undef BGC
#endif
#endif
! 7.1 If defined, CROP model is used
#undef CROP
!    Conflicts : only used when BGC is defined
#ifndef BGC
#undef CROP
#endif

! 8. If defined, open Land use and land cover change mode.
#undef LULCC

! 9. If defined, data assimilation is used.
#undef DataAssimilation
#if (defined DataAssimilation)
#define LULC_IGBP
#undef LULC_USGS
#undef LULC_IGBP_PFT
#undef LULC_IGBP_PC
#endif

! 10. Interface to AI model.
#undef USESplitAI

! 11. External lake models.
#undef EXTERNAL_LAKE

! 12. Roughness length and zero-plane displacement (z0m & d) scheme:
!     Select one of the following options:
!       0: 2024 (default)
!       1: 2014
!       2: CLM3
!       3: CLM4
!       4: CM
!       5: Raupach
!     Available schemes for LULC_IGBP_PC types: only 2024, Raupach
!     Default: 2024.
#define Z0M_SCHEME 0
!    Conflicts: LULC_IGBP_PC only supports 2024 (0) and Raupach (5)
#if (defined LULC_IGBP_PC)
#if (Z0M_SCHEME != 0) && (Z0M_SCHEME != 5)
#undef Z0M_SCHEME
#define Z0M_SCHEME 0
#endif
#endif
