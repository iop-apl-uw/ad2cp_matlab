% Copyright (c) 2025  University of Washington.

% Redistribution and use in source and binary forms, with or without
% modification, are permitted provided that the following conditions are met:

% 1. Redistributions of source code must retain the above copyright notice, this
%    list of conditions and the following disclaimer.

% 2. Redistributions in binary form must reproduce the above copyright notice,
%    this list of conditions and the following disclaimer in the documentation
%    and/or other materials provided with the distribution.

% 3. Neither the name of the University of Washington nor the names of its
%    contributors may be used to endorse or promote products derived from this
%    software without specific prior written permission.

% THIS SOFTWARE IS PROVIDED BY THE UNIVERSITY OF WASHINGTON AND CONTRIBUTORS “AS
% IS” AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
% DISCLAIMED. IN NO EVENT SHALL THE UNIVERSITY OF WASHINGTON OR CONTRIBUTORS BE
% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
% GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
% HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
% LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
% OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

%% figures

glbl = param.VEHICLE_MODEL;

Uocn_lim = [-1 1]*0.5;
Uttw_lim = [-1 1]*0.5;
W_lim = [-1 1]*0.25;


%% vehicle velocity (TTW)
figure(1);
clf


fr = 0.07;

time0 = glider.time0;
time_lim = ([min(adcp_inv.glider_time) max(adcp_inv.glider_time)]-time0)/60;

subplot(2,2,1);
plot((glider.time-time0)/60,glider.model_uttw,'b-')
hold on
plot((adcp_inv.glider_time-time0)/60,adcp_inv.glider_uttw,'r','linewidth',2)
hold off
ylim(Uttw_lim)
xlim(time_lim);
ylabel('U (m/s)');
set(gca,'fontsize',16)
h = legend(glbl,'Inverse ttw');
set(h,'fontsize',10);
title('u ttw of the glider')
grid on


subplot(2,2,2);
plot((glider.time-time0)/60, glider.model_vttw,'b-')
hold on
plot((adcp_inv.glider_time-time0)/60, adcp_inv.glider_vttw,'r','linewidth',2)
hold off
ylim(Uttw_lim)
xlim(time_lim)
ylabel('U (m/s)');
set(gca,'fontsize',16)
h = legend(glbl,'Inverse ttw');
set(h,'fontsize',10);
title('v ttw of the glider')
grid on


subplot(2,2,3);
plot((glider.time-time0)/60, glider.model_wttw,'b-')
hold on
plot((glider.time-time0)/60, glider.W0,'k-')
plot((adcp_inv.glider_time-time0)/60, adcp_inv.glider_wttw,'r','linewidth',2)
hold off
axis tight
xlim(time_lim)
ylim(W_lim)
ylabel('W (m/s)')
set(gca,'fontsize',16)
h = legend(glbl,'dPdt','Inverse ttw','location','se');
set(h,'fontsize',10);
title('w ttw of the glider')
grid on
xlabel('dive time  [min]')

subplot(2,2,4);
plot((adcp_inv.glider_time-time0)/60, adcp_inv.glider_uocn,'r','linewidth',2)
hold on
plot((adcp_inv.glider_time-time0)/60, adcp_inv.glider_vocn,'k','linewidth',2)
plot((adcp_inv.glider_time-time0)/60, adcp_inv.glider_wocn,'color',[0.4 0.7 0.6],'linewidth',2)
for k=1:length(param.gps_constraints.UVbt)
  ii = find(adcp_inv.glider_time>=param.gps_constraints.TL(k,1) & adcp_inv.glider_time<=param.gps_constraints.TL(k,2));
  index = find(adcp_inv.glider_time>=param.gps_constraints.TL(k,1) & adcp_inv.glider_time<=param.gps_constraints.TL(k,2));
  plot((adcp_inv.glider_time(ii)-time0)/60, ones(size(ii))*real(param.gps_constraints.UVbt(k))-mean(adcp_inv.glider_uttw(index)),'--r','linewidth',1)
  plot((adcp_inv.glider_time(ii)-time0)/60, ones(size(ii))*mean(adcp_inv.glider_uocn(index)),':r','linewidth',2)
  plot((adcp_inv.glider_time(ii)-time0)/60, ones(size(ii))*imag(param.gps_constraints.UVbt(k))-mean(adcp_inv.glider_vttw(index)),'--k','linewidth',1)
  plot((adcp_inv.glider_time(ii)-time0)/60, ones(size(ii))*mean(adcp_inv.glider_vocn(index)),':k','linewidth',2)
end

hold off
axis tight
xlim(time_lim)
ylim(Uocn_lim)
set(gca,'ytick',[Uocn_lim(1):0.25:Uocn_lim(2)])
ylabel('U (m/s)')
xlabel('dive time  [min]')
set(gca,'fontsize',16)
h = legend('u ocean inverse','v ocean inverse','w ocean inverse','constrain u dac','solution u dac','location','se');
set(h,'fontsize',10);
title('Ocean u,v,w at the glider')
grid on


%%%%%%%%%%%%%%%%

figure(2)
clf



subplot(2,2,1);
[~,imax]=max(adcp_inv.glider_z);
plot(adcp_inv.glider_uttw(1:imax),adcp_inv.glider_z(1:imax),'r','linewidth',1)
hold on
[~,imax]=max(glider.ctd_depth);
plot(glider.model_uttw(1:imax),glider.ctd_depth(1:imax),'b-','linewidth',1)
hold off
set(gca,'ydir','rev')
axis tight
ylim([min(adcp_inv.glider_z) max(adcp_inv.glider_z)]);
xlim(Uttw_lim)
ylabel('Depth (m)')
set(gca,'fontsize',16)
h= legend('Inverse',glbl);
set(h,'fontsize',10);
ylabel('depth [m]')
title('u ttw (dncast only)')

subplot(2,2,2);
[~,imax]=max(adcp_inv.glider_z);
plot(adcp_inv.glider_vttw(1:imax),adcp_inv.glider_z(1:imax),'r','linewidth',1)
hold on
[~,imax]=max(glider.ctd_depth);
plot(glider.model_vttw(1:imax),glider.ctd_depth(1:imax),'b-','linewidth',1)
hold off
set(gca,'ydir','rev')
axis tight
xlim(Uttw_lim)
ylim([min(adcp_inv.glider_z) max(adcp_inv.glider_z)]);
set(gca,'fontsize',16)
h= legend('Inverse',glbl);
set(h,'fontsize',10);

title('v ttw (dncast only)')


subplot(2,2,3);
plot(adcp_inv.profile_uocn(:,1:2),adcp_inv.profile_z, 'r','linewidth',2)
hold on
ii = find(param.gps_constraints.dac==1);
index = find(adcp_inv.glider_time>=param.gps_constraints.TL(ii,1) & adcp_inv.glider_time<=param.gps_constraints.TL(ii,2));
zz = [min(adcp_inv.glider_z(index)) max(adcp_inv.glider_z(index))];
plot([1 1]*(real(param.gps_constraints.UVbt(k))-mean(adcp_inv.glider_uttw(index))), zz,'--k','linewidth',1)
plot([1 1]*mean(adcp_inv.glider_uocn(index)), zz,':r','linewidth',2)
hold off
xlim(Uocn_lim)
ylim([min(adcp_inv.glider_z) max(adcp_inv.glider_z)]);
xlabel('[m/s]')
ylabel('depth [m]')
set(gca,'ydir','rev')
grid on
title('Ocean u at the glider')
set(gca,'fontsize',16)

subplot(2,2,4);
plot(adcp_inv.profile_vocn(:,1:2),adcp_inv.profile_z, 'r','linewidth',2)
hold on
ii = find(param.gps_constraints.dac==1);
index = find(adcp_inv.glider_time>=param.gps_constraints.TL(ii,1) & adcp_inv.glider_time<=param.gps_constraints.TL(ii,2));
zz = [min(adcp_inv.glider_z(index)) max(adcp_inv.glider_z(index))];
plot([1 1]*(imag(param.gps_constraints.UVbt(k))-mean(adcp_inv.glider_vttw(index))), zz,'--k','linewidth',1)
plot([1 1]*mean(adcp_inv.glider_vocn(index)), zz,':r','linewidth',2)
hold off
xlim(Uocn_lim)
ylim([min(adcp_inv.glider_z) max(adcp_inv.glider_z)]);
set(gca,'ydir','rev')
grid on
title('Ocean v at the glider')
xlabel('[m/s]')
set(gca,'fontsize',16)



%% Track over ground. 


% glider flight model
dt = diff(glider.ctd_time');  dt = [dt(1) 0.5*(dt(1:end-1)+dt(2:end)) dt(end)]; % in seconds
[~,i0]=min(abs(glider.ctd_time-glider.time0));
x_ttw_model = cumsum(glider.model_uttw'.*dt,'omitnan');  
x_ttw_model=x_ttw_model-x_ttw_model(i0); % adjust origin to beginning of the dive
y_ttw_model = cumsum(glider.model_vttw'.*dt,'omitnan');  
y_ttw_model=y_ttw_model-y_ttw_model(i0); % adjust origin to beginning of the dive

x_total_model = cumsum((glider.model_uttw'+glider.depth_avg_curr_east).*dt,'omitnan');  
x_total_model=x_total_model-x_total_model(i0); % adjust origin to beginning of the dive
y_total_model = cumsum((glider.model_vttw'+glider.depth_avg_curr_north).*dt,'omitnan');  
y_total_model=y_total_model-y_total_model(i0); % adjust origin to beginning of the dive


% Solution
dt = diff(adcp_inv.glider_time);  dt = [dt(1) 0.5*(dt(1:end-1)+dt(2:end)) dt(end)]; % in seconds
[~,i0]=min(abs(adcp_inv.glider_time-glider.time0));
x_total_solution = cumsum((adcp_inv.glider_uttw+adcp_inv.glider_uocn).*dt,'omitnan'); 
x_total_solution=x_total_solution-x_total_solution(i0); % adjust origin to beginning of the dive
x_ttw_solution = cumsum(adcp_inv.glider_uttw.*dt,'omitnan'); 
x_ttw_solution=x_ttw_solution-x_ttw_solution(i0); % adjust origin to beginning of the dive

y_total_solution = cumsum((adcp_inv.glider_vttw+adcp_inv.glider_vocn).*dt,'omitnan'); 
y_total_solution=y_total_solution-y_total_solution(i0); % adjust origin to beginning of the dive
y_ttw_solution = cumsum(adcp_inv.glider_vttw.*dt,'omitnan'); 
y_ttw_solution=y_ttw_solution-y_ttw_solution(i0); % adjust origin to beginning of the dive

% GPS already done


XL = [min([x_total_solution x_total_model]) max([x_total_solution x_total_model])];
YL = [min([y_total_solution y_total_model]) max([y_total_solution y_total_model])];

% minimum aspect ratio
if diff(XL)>2*diff(YL)
  XL = XL+[-1 +1]*0.1*diff(XL);
  YL = YL+[-1 +1]*0.3*diff(XL);
elseif diff(YL)>2*diff(XL)
  XL = XL+[-1 +1]*0.3*diff(YL);
  YL = YL+[-1 +1]*0.1*diff(YL);
else
  XL = XL+[-1 +1]*0.1*diff(XL);
  YL = YL+[-1 +1]*0.1*diff(YL);
end

figure(3)
clf
plot(glider.gps.XY,'d:');
hold on
plot(x_total_solution, y_total_solution,'b','linewidth',2); % total speed over ground from the inverse
plot(x_total_model, y_total_model,'r','linewidth',2); % total speed over ground from the flight model
plot(x_ttw_solution, y_ttw_solution,'linewidth',1,'color',[1 0.5 0.5])       % speed through the water from the inverse
plot(x_ttw_model, y_ttw_model,'linewidth',1,'color',[0.5 0.5 1]) % speed through the water from the model
ii = find(adcp_inv.glider_time>=glider.time0 & adcp_inv.glider_time<=glider.time1); % underwater, according to ctd data
plot(x_total_solution(ii), y_total_solution(ii),'b','linewidth',3); % total speed over ground from the inverse

hold off
xlim(XL)
ylim(YL)
daspect([1 1 1]);
grid on
xlabel('Easting [m]');
ylabel('Northing [m]');
h = legend('GPS','Inverse total speed of glider',[glbl,' total speed of glider'],'Inverse ttw',[glbl,' ttw']);
set(h,'fontsize',10);

title([glider_label,'  dive',num2str(dive)])
set(gca,'fontsize',16)

