#include <define.h>

MODULE MOD_SnowFraction

!-----------------------------------------------------------------------
   USE MOD_Precision
   USE MOD_SPMD_Task
   IMPLICIT NONE
   SAVE

! PUBLIC MEMBER FUNCTIONS:
   PUBLIC :: snowfraction
#if (defined LULC_IGBP_PFT || defined LULC_IGBP_PC)
   PUBLIC :: snowfraction_pftwrap
#endif


!-----------------------------------------------------------------------

CONTAINS

!-----------------------------------------------------------------------


   SUBROUTINE snowfraction (lai,sai,z0m,zlnd,scv,snowdp,wt,sigf,fsno)

!-----------------------------------------------------------------------
! !DESCRIPTION:
!  Provide snow cover fraction
!
!  Original author: Yongjiu Dai, /09/1999/, /04/2014/
!
! !REVISIONS:
!  10/2019, Hua Yuan: removed fveg to be compatible with PFT
!           classification
!
!-----------------------------------------------------------------------

   USE MOD_Precision
   IMPLICIT NONE

!-------------------------- Dummy Arguments ----------------------------
   real(r8), intent(in) :: scv    ! snow water equivalent [mm or kg/m3]
   real(r8), intent(in) :: snowdp ! snow depth [m]
   real(r8), intent(in) :: z0m    ! aerodynamic roughness length [m]
   real(r8), intent(in) :: zlnd   ! aerodynamic roughness length over soil surface [m]
   real(r8), intent(in) :: lai    ! leaf area index [-]
   real(r8), intent(in) :: sai    ! stem area index [-]

   real(r8), intent(out) :: wt    ! fraction of vegetation covered with snow [-]
   real(r8), intent(out) :: sigf  ! fraction of veg cover, excluding snow-covered veg [-]
   real(r8), intent(out) :: fsno  ! fraction of soil covered by snow [-]

!-------------------------- Local Variables ----------------------------
   real(r8) :: fmelt              ! dimensionless melting factor
   real(r8), parameter :: m = 1.0 ! the value of m used in CLM4.5 is 1.0.
                                  ! WHILE the value of m given by Niu et al (2007) is 1.6
                                  ! WHILE Niu (2012) suggested 3.0

!-----------------------------------------------------------------------
      IF(lai+sai > 1e-6) THEN
         ! Fraction of vegetation buried (covered) by snow
         wt = 0.1*snowdp/z0m
         wt = wt/(1.+wt)

         ! Fraction of vegetation cover free of snow
         sigf = 1. - wt
      ELSE
         wt = 0.
         sigf = 1.
      ENDIF

! 10/16/2019, yuan:
      !IF(sigf < 0.001) sigf = 0.
      !IF(sigf > 0.999) sigf = 1.

! Fraction of soil covered by snow
      fsno = 0.0
      IF(snowdp > 0.) THEN
         fmelt = (scv/snowdp/100.) ** m
         fsno  = tanh(snowdp/(2.5 * zlnd * fmelt))
      ENDIF

   END SUBROUTINE snowfraction

#if (defined LULC_IGBP_PFT || defined LULC_IGBP_PC)
   SUBROUTINE snowfraction_pftwrap (ipatch,zlnd,scv,snowdp,wt,sigf,fsno)

!-----------------------------------------------------------------------
! !DESCRIPTION:
!  A wrap SUBROUTINE to calculate snow cover fraction for PFT|PC run
!
! !REVISIONS:
!
!  06/2019, Hua Yuan: initial code adapted from snowfraction() by
!           Yongjiu Dai
!
!  08/2019, Hua Yuan: removed fveg to be compatible with PFT
!           classification
!
!-----------------------------------------------------------------------

   USE MOD_Precision
   USE MOD_LandPFT
   USE MOD_Vars_PFTimeInvariants
   USE MOD_Vars_PFTimeVariables
   IMPLICIT NONE

!-------------------------- Dummy Arguments ----------------------------
   integer,  intent(in) :: ipatch ! patch index

   real(r8), intent(in) :: zlnd   ! aerodynamic roughness length over soil surface [m]
   real(r8), intent(in) :: scv    ! snow water equivalent [mm or kg/m3]
   real(r8), intent(in) :: snowdp ! snow depth [m]

   real(r8), intent(out) :: wt    ! fraction of vegetation covered with snow [-]
   real(r8), intent(out) :: sigf  ! fraction of veg cover, excluding snow-covered veg [-]
   real(r8), intent(out) :: fsno  ! fraction of soil covered by snow [-]

!-------------------------- Local Variables ----------------------------
   real(r8) :: fmelt              ! dimensionless melting factor
   real(r8), parameter :: m = 1.0 ! the value of m used in CLM4.5 is 1.0.
                                  ! WHILE the value of m given by Niu et al (2007) is 1.6
                                  ! WHILE Niu (2012) suggested 3.0

   integer i, p, ps, pe
   real(r8) wt_tmp
!-----------------------------------------------------------------------

      wt_tmp = 0.
      ps = patch_pft_s(ipatch)
      pe = patch_pft_e(ipatch)

      ! Check numpft and z0m_p allocation
      write(*,*) 'INFO: Entering snowfraction_pftwrap'
      write(*,*) 'numpft:', numpft
      IF (allocated(z0m_p)) THEN
         write(*,*) 'z0m_p is allocated, size:', size(z0m_p)
      ELSE
         write(*,*) 'z0m_p is NOT allocated!'
         ! Allocate z0m_p here
         IF (numpft > 0) THEN
            write(*,*) 'INFO: Allocating z0m_p array with size:', numpft
            allocate (z0m_p(numpft))
            z0m_p(:) = 0.1  ! Set a default value
            write(*,*) 'INFO: z0m_p allocated successfully'
         END IF
      END IF
      write(*,*) 'ipatch:', ipatch, 'ps:', ps, 'pe:', pe

      DO i = ps, pe
         p = pftclass(i)

         IF(tlai_p(i)+tsai_p(i) > 1.e-6) THEN
            ! Check if z0m_p is allocated and i is within bounds
            IF (.NOT. allocated(z0m_p)) THEN
               write(*,*) 'ERROR: z0m_p is not allocated!'
               write(*,*) 'ipatch:', ipatch, 'i:', i, 'ps:', ps, 'pe:', pe
               write(*,*) 'numpft:', numpft
               STOP
            END IF
            IF (i < 1 .OR. i > size(z0m_p)) THEN
               write(*,*) 'ERROR: i out of bounds for z0m_p!'
               write(*,*) 'i:', i, 'z0m_p size:', size(z0m_p)
               write(*,*) 'ipatch:', ipatch, 'ps:', ps, 'pe:', pe
               write(*,*) 'numpft:', numpft
               STOP
            END IF
            ! Check z0m_p(i) value
            IF (z0m_p(i) <= 0.) THEN
               write(*,*) 'ERROR: z0m_p(i) is <= 0!'
               write(*,*) 'i:', i, 'z0m_p(i):', z0m_p(i)
               write(*,*) 'ipatch:', ipatch, 'ps:', ps, 'pe:', pe
               STOP
            END IF
            
            ! Fraction of vegetation buried (covered) by snow
            wt = 0.1*snowdp/z0m_p(i)
            wt = wt/(1.+wt)

            ! Fraction of vegetation cover free of snow
            sigf_p(i) = 1. - wt
         ELSE
            wt = 0.
            sigf_p(i) = 1.
         ENDIF

         ! snow on vegetation, USE snowdp to calculate buried fraction
         IF ( DEF_VEG_SNOW .and. tlai_p(i)+tsai_p(i) > 1.e-6 ) THEN
            ! for trees, use hbot, htop to determine how much lsai being buried.
            IF (p.gt.0 .and. p.le.8) THEN
               wt = max(0., (snowdp-hbot_p(i))) / (htop_p(i)-hbot_p(i))
               wt = min(wt, 1.)
               sigf_p(i) = 1. - wt
            ENDIF
         ENDIF

         wt_tmp = wt_tmp + wt*pftfrac(i)
      ENDDO

      wt   = wt_tmp
      sigf = sum(sigf_p(ps:pe) * pftfrac(ps:pe))

      ! Fraction of soil covered by snow
      fsno = 0.0
      IF(snowdp > 0.) THEN
         fmelt = (scv/snowdp/100.) ** m
         fsno  = tanh(snowdp/(2.5 * zlnd * fmelt))
      ENDIF

   END SUBROUTINE snowfraction_pftwrap
#endif

END MODULE MOD_SnowFraction
! ---------- EOP ------------
