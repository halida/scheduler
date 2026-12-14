class PlansController < SimpleController

  def index
    @items = Scheduler::Searcher.plans(@items, params)
  end

  def show
    self.check_during([Date.today-1.day, Date.today+4.day])
  end

  def executions
    self.check_during([Date.today-1.day, Date.today+4.day])
    @executions = search_executions(@item.executions)
  end

  # Turbo Frame fragment for the shared data modal (no layout).
  def parameters
    render layout: false
  end

  def op
    result = @item.workflow.op(params[:type])
    redirect_to(result[:target], notice: result[:msg])
  end

  private
  def resource_params
    params.require(:item).permit(
      :title, :description,
      :application_id, :execution_method_id,
      :parameters_text, :waiting, :enabled, :review_only
    )
  end

end
