class RoutinesController < SimpleController
  # Preview takes top-level config/timezone/modify params, not :item.
  skip_load_and_authorize_resource only: :preview

  def index
    redirect_to :plan
  end

  def show
    redirect_to @item.plan
  end

  # JSON preview for the cron editor: human description + next run times.
  def preview
    config = params[:config].to_s
    timezone = params[:timezone].presence || User.timezones.keys.first.to_s
    runs = Scheduler::Schedule.next_runs(
      config, timezone, Time.current, count: 5, modify: params[:modify],
    )
    render json: {
      description: Scheduler::Schedule.description(config),
      next_runs: runs.map { |t| t.strftime("%Y-%m-%d %H:%M:%S %Z") },
    }
  rescue => e
    render json: { error: e.message }
  end

  protected

  def after_deploy_path
    @item.plan
  end

  def resource_params
    params.require(:item).permit(:plan_id, :config, :timezone, :enabled, :modify)
  end
end
